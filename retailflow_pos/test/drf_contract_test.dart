import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retailflow_pos/app/config/app_config.dart';
import 'package:retailflow_pos/core/errors/app_failure.dart';
import 'package:retailflow_pos/core/network/api_client.dart';
import 'package:retailflow_pos/core/network/token_storage.dart';
import 'package:retailflow_pos/features/auth/data/drf_auth_repository.dart';
import 'package:retailflow_pos/features/auth/domain/auth_user.dart';
import 'package:retailflow_pos/features/categories/domain/category.dart';
import 'package:retailflow_pos/features/categories/data/drf_category_repository.dart';
import 'package:retailflow_pos/features/inventory/domain/inventory_models.dart';
import 'package:retailflow_pos/features/inventory/data/drf_inventory_repository.dart';
import 'package:retailflow_pos/features/pos/data/drf_pos_repository.dart';
import 'package:retailflow_pos/features/pos/domain/pos_models.dart';
import 'package:retailflow_pos/features/products/data/drf_product_repository.dart';
import 'package:retailflow_pos/features/products/data/mock_product_repository.dart';
import 'package:retailflow_pos/features/products/domain/product.dart';
import 'package:retailflow_pos/features/transactions/domain/transaction.dart';
import 'package:retailflow_pos/shared/models/user_role.dart';
import 'package:retailflow_pos/shared/providers/core_providers.dart';
import 'package:retailflow_pos/shared/providers/repository_providers.dart';

void main() {
  test('auth/me memberships select store-specific role and store', () {
    final user = AuthUser.fromJson(
      {
        'id': 7,
        'full_name': 'Store Operator',
        'email': 'operator@example.test',
        'memberships': [
          {
            'store_id': 'store-a',
            'store_name': 'Store A',
            'role': 'OWNER',
          },
          {
            'store_id': 'store-b',
            'store_name': 'Store B',
            'role': 'INVENTORY_STAFF',
          },
        ],
      },
      selectedStoreId: 'store-b',
    );

    expect(user.storeId, 'store-b');
    expect(user.storeName, 'Store B');
    expect(user.role, UserRole.inventoryStaff);
    expect(user.memberships, hasLength(2));
  });

  test('Django product fields map is_active and category_id correctly', () {
    final product = Product.fromJson({
      'id': 'product-1',
      'name': 'Tea',
      'sku': 'TEA-1',
      'category_id': 'category-1',
      'category_name': 'Tea',
      'selling_price': '12.50',
      'is_active': false,
      'stock_quantity': 6,
    });

    expect(product.categoryId, 'category-1');
    expect(product.sellingPrice, 12.5);
    expect(product.status, ProductStatus.inactive);
    expect(product.stockQuantity, 6);
  });

  test('inventory and movement serializers consume backend field names', () {
    final inventory = InventoryItem.fromJson({
      'product_id': 'product-1',
      'product_name': 'Tea',
      'sku': 'TEA-1',
      'category_name': 'Tea',
      'current_stock': 4,
      'low_stock_threshold': 10,
    });
    final movement = StockMovement.fromJson({
      'id': 'movement-1',
      'product_id': 'product-1',
      'product_name': 'Tea',
      'sku': 'TEA-1',
      'type': 'stock_out',
      'quantity_delta': -2,
      'before_stock': 6,
      'after_stock': 4,
      'resulting_stock': 4,
      'reason': 'Cycle count',
      'performed_by': 'Owner',
      'created_at': '2026-12-02T10:00:00+07:00',
    });

    expect(inventory.currentStock, 4);
    expect(movement.quantityDelta, -2);
    expect(movement.resultingStock, 4);
    expect(movement.reason, 'Cycle count');
  });

  test('API login stores tokens and the first real store membership', () async {
    final storage = InMemoryTokenStorage();
    final adapter = _QueueAdapter((request, _) {
      expect(request.path, '/api/v1/auth/login/');
      expect(request.data, {
        'email': 'owner@example.test',
        'password': 'secret',
      });
      return _jsonResponse({
        'access': 'access-1',
        'refresh': 'refresh-1',
        'user': {
          'id': 1,
          'email': 'owner@example.test',
          'full_name': 'Owner',
          'memberships': [
            {
              'store_id': 'store-real-uuid',
              'store_name': 'Actual Store',
              'role': 'OWNER',
            },
          ],
        },
      });
    });
    final repository = DrfAuthRepository(
      apiClient: _client(storage, adapter),
      tokenStorage: storage,
    );

    final session = await repository.login(
      email: ' owner@example.test ',
      password: 'secret',
    );

    expect(session.user.storeId, 'store-real-uuid');
    expect(await storage.getAccessToken(), 'access-1');
    expect(await storage.getRefreshToken(), 'refresh-1');
    expect(await storage.getStoreId(), 'store-real-uuid');
  });

  test('expired access token refreshes and retries with store context',
      () async {
    final storage = InMemoryTokenStorage();
    await storage.saveTokens(
        accessToken: 'old-access', refreshToken: 'refresh');
    await storage.saveStoreId('selected-store');
    var originalRequests = 0;
    final adapter = _QueueAdapter((request, _) {
      if (request.path == '/api/v1/transactions/') {
        originalRequests += 1;
        if (originalRequests == 1) {
          return _jsonResponse({'detail': 'Token is invalid or expired.'}, 401);
        }
        expect(request.headers['Authorization'], 'Bearer new-access');
        expect(request.headers['X-Store-ID'], 'selected-store');
        return _jsonResponse(_transactionJson());
      }
      expect(request.path, '/api/v1/auth/refresh/');
      expect(request.data, {'refresh': 'refresh'});
      return _jsonResponse({'access': 'new-access', 'refresh': 'rotated'});
    });

    final result = await _client(storage, adapter).post<TransactionRecord>(
      '/api/v1/transactions/',
      data: const {'idempotency_key': 'retry-key'},
      parser: (data) =>
          TransactionRecord.fromJson(data as Map<String, dynamic>),
    );

    expect(result.receiptNumber, 'RF-2026-0001');
    expect(originalRequests, 2);
    expect(await storage.getAccessToken(), 'new-access');
    expect(await storage.getRefreshToken(), 'rotated');
  });

  test('failed JWT refresh clears local session and expires auth state',
      () async {
    final storage = InMemoryTokenStorage();
    await storage.saveTokens(accessToken: 'expired', refreshToken: 'revoked');
    await storage.saveStoreId('selected-store');
    var expiredCallbacks = 0;
    final adapter = _QueueAdapter((request, _) =>
        _jsonResponse({'detail': 'Token is invalid or expired.'}, 401));
    final client = ApiClient(
      config: _config(useMockData: false),
      tokenStorage: storage,
      onSessionExpired: () => expiredCallbacks += 1,
      httpClientAdapter: adapter,
    );

    await expectLater(
      client.get<void>('/api/v1/auth/me/', parser: (_) {}),
      throwsA(isA<UnauthorizedFailure>()),
    );

    expect(expiredCallbacks, 1);
    expect(await storage.getAccessToken(), isNull);
    expect(await storage.getRefreshToken(), isNull);
    expect(await storage.getStoreId(), isNull);
  });

  test('checkout posts only backend-authoritative fields and idempotency key',
      () async {
    final storage = InMemoryTokenStorage();
    await storage.saveTokens(accessToken: 'access', refreshToken: 'refresh');
    await storage.saveStoreId('store-id');
    final adapter = _QueueAdapter((request, _) {
      expect(request.path, '/api/v1/transactions/');
      expect(request.headers['Idempotency-Key'], 'stable-key');
      expect(request.headers['X-Store-ID'], 'store-id');
      expect(request.data, {
        'idempotency_key': 'stable-key',
        'payment_method': 'cash',
        'amount_tendered': 100,
        'discount_amount': 0,
        'items': [
          {'product_id': 'product-1', 'quantity': 2},
        ],
      });
      return _jsonResponse(_transactionJson());
    });
    const checkout = CheckoutRequest(
      idempotencyKey: 'stable-key',
      items: [
        CartItem(
            product: Product(
              id: 'product-1',
              name: 'Tea',
              sku: 'TEA-1',
              categoryId: 'category-1',
              categoryName: 'Tea',
              sellingPrice: 12.5,
              costPrice: 1,
              stockQuantity: 9,
            ),
            quantity: 2)
      ],
      discountAmount: 0,
      taxRatePercent: 8.5,
      paymentMethod: PaymentMethod.cash,
      amountTendered: 100,
      cashierName: 'Ignored by backend',
    );
    final result = await DrfPosRepository(
      apiClient: _client(storage, adapter),
    ).submitTransaction(checkout);

    expect(result.grandTotal, 25);
    expect(result.items.single.lineTotal, 25);
  });

  test('backend error detail is preserved in application failure', () async {
    final adapter = _QueueAdapter((request, _) =>
        _jsonResponse({'detail': 'Insufficient stock for Tea.'}, 409));

    await expectLater(
      _client(InMemoryTokenStorage(), adapter).get<void>(
        '/api/v1/transactions/',
        parser: (_) {},
      ),
      throwsA(
        isA<ConflictFailure>().having(
          (failure) => failure.message,
          'message',
          'Insufficient stock for Tea.',
        ),
      ),
    );
  });

  test('mode selection explicitly chooses mock or DRF repositories', () {
    final mockContainer = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(_config(useMockData: true)),
      ],
    );
    final apiContainer = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(_config(useMockData: false)),
      ],
    );
    addTearDown(mockContainer.dispose);
    addTearDown(apiContainer.dispose);

    expect(mockContainer.read(productRepositoryProvider),
        isA<MockProductRepository>());
    expect(apiContainer.read(productRepositoryProvider),
        isA<DrfProductRepository>());
    expect(apiContainer.read(appConfigProvider).useMockData, isFalse);
  });

  test('category backend representation parses without unsupported fields', () {
    final category = Category.fromJson({
      'id': 'category-1',
      'name': 'Beverages',
      'description': 'Drinks',
    });
    expect(category.name, 'Beverages');
    expect(category.description, 'Drinks');
  });

  test('category lists follow every page in Django pagination', () async {
    final adapter = _QueueAdapter((request, _) {
      final page = request.queryParameters['page'];
      if (page == 1) {
        return _jsonResponse({
          'count': 2,
          'next': 'http://127.0.0.1:8000/api/v1/categories/?page=2',
          'previous': null,
          'results': [
            {'id': 'c1', 'name': 'A'},
          ],
        });
      }
      return _jsonResponse({
        'count': 2,
        'next': null,
        'previous': 'page=1',
        'results': [
          {'id': 'c2', 'name': 'B'},
        ],
      });
    });

    final categories = await DrfCategoryRepository(
      apiClient: _client(InMemoryTokenStorage(), adapter),
    ).fetchCategories();

    expect(categories.map((item) => item.name), ['A', 'B']);
    expect(adapter.requests, hasLength(2));
  });

  test('stock adjustment uses verified inventory endpoint contract', () async {
    final adapter = _QueueAdapter((request, _) {
      expect(request.path, '/api/v1/inventory/adjustments/');
      expect(request.data, {
        'product_id': 'product-1',
        'type': 'stock_in',
        'quantity': 3,
        'reason': 'Delivery received',
      });
      return _jsonResponse({'id': 'movement-1'}, 201);
    });

    await DrfInventoryRepository(
      apiClient: _client(InMemoryTokenStorage(), adapter),
    ).submitAdjustment(
      const StockAdjustmentInput(
        productId: 'product-1',
        type: StockAdjustmentType.stockIn,
        quantity: 3,
        reason: 'Delivery received',
      ),
    );
  });

  test('product create sends only supported Django fields', () async {
    final adapter = _QueueAdapter((request, _) {
      expect(request.path, '/api/v1/products/');
      expect(request.data, {
        'name': 'Tea',
        'sku': 'TEA-1',
        'category_id': 'category-1',
        'selling_price': 12.5,
        'is_active': false,
      });
      return _jsonResponse({
        'id': 'product-1',
        'name': 'Tea',
        'sku': 'TEA-1',
        'category_id': 'category-1',
        'category_name': 'Beverages',
        'selling_price': '12.50',
        'is_active': false,
        'stock_quantity': 0,
      }, 201);
    });

    final product = await DrfProductRepository(
      apiClient: _client(InMemoryTokenStorage(), adapter),
    ).createProduct(
      const ProductInput(
        name: 'Tea',
        sku: 'TEA-1',
        barcode: '',
        categoryId: 'category-1',
        categoryName: 'Beverages',
        sellingPrice: 12.5,
        costPrice: 0,
        stockQuantity: 0,
        lowStockThreshold: 10,
        status: ProductStatus.inactive,
      ),
    );

    expect(product.status, ProductStatus.inactive);
    expect(product.stockQuantity, 0);
  });

  test('product image uses the product scoped multipart endpoint', () async {
    final adapter = _QueueAdapter((request, _) {
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/products/product-1/image/');
      expect(request.contentType, startsWith('multipart/form-data'));
      final data = request.data as FormData;
      expect(data.files, hasLength(1));
      expect(data.files.single.key, 'image');
      expect(data.files.single.value.filename, 'tea.png');
      return _jsonResponse({
        'id': 'product-1',
        'name': 'Tea',
        'sku': 'TEA-1',
        'category_id': 'category-1',
        'category_name': 'Beverages',
        'selling_price': '12.50',
        'is_active': true,
        'stock_quantity': 0,
        'image_url': 'http://127.0.0.1:8000/media/products/tea.png',
      });
    });

    final product = await DrfProductRepository(
      apiClient: _client(InMemoryTokenStorage(), adapter),
    ).uploadProductImage(
      'product-1',
      Uint8List.fromList([137, 80, 78, 71]),
      'tea.png',
    );

    expect(product.imageUrl, 'http://127.0.0.1:8000/media/products/tea.png');
  });
}

AppConfig _config({required bool useMockData}) => AppConfig(
      apiBaseUrl: 'http://127.0.0.1:8000',
      useMockData: useMockData,
      environmentName: 'test',
    );

ApiClient _client(TokenStorage storage, HttpClientAdapter adapter) => ApiClient(
      config: _config(useMockData: false),
      tokenStorage: storage,
      onSessionExpired: () {},
      httpClientAdapter: adapter,
    );

Map<String, dynamic> _transactionJson() => {
      'id': 'transaction-1',
      'receipt_number': 'RF-2026-0001',
      'cashier_name': 'Cashier',
      'items': [
        {
          'product_id': 'product-1',
          'product_name': 'Tea',
          'sku': 'TEA-1',
          'unit_price': '12.50',
          'quantity': 2,
          'line_total': '25.00',
        },
      ],
      'subtotal': '25.00',
      'discount_amount': '0.00',
      'tax_amount': '0.00',
      'grand_total': '25.00',
      'payment_method': 'cash',
      'payment_status': 'paid',
      'amount_tendered': '100.00',
      'change_due': '75.00',
      'created_at': '2026-12-02T10:00:00+07:00',
    };

ResponseBody _jsonResponse(Object body, [int statusCode = 200]) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType]
      },
    );

class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this._respond);

  final ResponseBody Function(RequestOptions request, int requestIndex)
      _respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final index = requests.length;
    requests.add(options);
    return _respond(options, index);
  }

  @override
  void close({bool force = false}) {}
}
