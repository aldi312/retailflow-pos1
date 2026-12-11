import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retailflow_pos/app/config/app_config.dart';
import 'package:retailflow_pos/core/errors/app_failure.dart';
import 'package:retailflow_pos/core/network/token_storage.dart';
import 'package:retailflow_pos/features/pos/application/pos_controller.dart';
import 'package:retailflow_pos/features/pos/data/mock_pos_repository.dart';
import 'package:retailflow_pos/features/pos/domain/pos_models.dart';
import 'package:retailflow_pos/features/pos/domain/pos_repository.dart';
import 'package:retailflow_pos/features/products/data/mock_product_repository.dart';
import 'package:retailflow_pos/features/products/domain/product.dart';
import 'package:retailflow_pos/features/transactions/data/mock_transaction_repository.dart';
import 'package:retailflow_pos/features/transactions/domain/transaction.dart';
import 'package:retailflow_pos/shared/providers/core_providers.dart';
import 'package:retailflow_pos/shared/providers/repository_providers.dart';

class _FailOncePosRepository implements PosRepository {
  _FailOncePosRepository(this.delegate);

  final PosRepository delegate;
  final List<CheckoutRequest> requests = [];

  @override
  Future<TransactionRecord> submitTransaction(CheckoutRequest request) {
    requests.add(request);
    if (requests.length == 1) {
      throw const NetworkFailure('Connection lost after submit.');
    }
    return delegate.submitTransaction(request);
  }
}

void main() {
  ProviderContainer createTestContainer({PosRepository? posRepository}) {
    return ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            apiBaseUrl: 'http://localhost:8000',
            useMockData: true,
            environmentName: 'test',
          ),
        ),
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
        if (posRepository != null)
          posRepositoryProvider.overrideWith((ref) => posRepository),
      ],
    );
  }

  const sampleProduct = Product(
    id: 'prod-101',
    name: 'Artisan Arabica Coffee Beans (250g)',
    sku: 'BEV-001',
    categoryId: 'cat-1',
    categoryName: 'Beverages',
    sellingPrice: 14.50,
    costPrice: 7.80,
    stockQuantity: 42,
  );

  test('PosController calculates subtotal, discount, and tax previews', () {
    final container = createTestContainer();
    addTearDown(container.dispose);

    final notifier = container.read(posControllerProvider.notifier);
    notifier.addProduct(sampleProduct);
    notifier.addProduct(sampleProduct);
    notifier.setDiscount(type: DiscountType.fixed, value: 4.00);

    final cart = container.read(posControllerProvider);
    expect(cart.totalUnits, 2);
    expect(cart.subtotal, closeTo(29.00, 0.001));
    expect(cart.discountAmount, closeTo(4.00, 0.001));
    expect(cart.estimatedTax(10.0), closeTo(2.50, 0.001));
    expect(cart.estimatedGrandTotal(10.0), closeTo(27.50, 0.001));
  });

  test('PosController submits demo transaction and clears cart', () async {
    final container = createTestContainer();
    addTearDown(container.dispose);

    final notifier = container.read(posControllerProvider.notifier);
    notifier.addProduct(sampleProduct);
    notifier.setPaymentMethod(PaymentMethod.card);

    final result = await notifier.submitCheckout(amountTendered: 20.0);
    expect(result, isNotNull);
    expect(result!.isDemoRecord, isTrue);
    expect(result.items.length, 1);

    final cartAfter = container.read(posControllerProvider);
    expect(cartAfter.items, isEmpty);
    expect(cartAfter.lastTransaction, equals(result));
  });

  test('quantity changes reject values above available stock and can remove',
      () {
    final container = createTestContainer();
    addTearDown(container.dispose);

    final notifier = container.read(posControllerProvider.notifier);
    notifier.addProduct(sampleProduct);
    notifier.updateQuantity(sampleProduct.id, 3);
    expect(container.read(posControllerProvider).items.single.quantity, 3);

    notifier.updateQuantity(sampleProduct.id, 43);
    expect(container.read(posControllerProvider).items.single.quantity, 3);
    expect(container.read(posControllerProvider).errorMessage, isNotNull);

    notifier.updateQuantity(sampleProduct.id, 0);
    expect(container.read(posControllerProvider).items, isEmpty);
  });

  test('checkout validates cash before sending and leaves stock untouched',
      () async {
    final products = MockProductRepository();
    final transactions = MockTransactionRepository();
    final repository = MockPosRepository(
      productRepository: products,
      transactionRepository: transactions,
    );
    const request = CheckoutRequest(
      idempotencyKey: 'cash-underpayment',
      items: [CartItem(product: sampleProduct, quantity: 1)],
      discountAmount: 0,
      taxRatePercent: 0,
      paymentMethod: PaymentMethod.cash,
      amountTendered: 1,
      cashierName: 'Test cashier',
    );

    await expectLater(
      repository.submitTransaction(request),
      throwsA(isA<ValidationFailure>()),
    );
    expect(
        (await products.fetchProductById(sampleProduct.id)).stockQuantity, 42);
    expect(transactions.allRecords, hasLength(3));
  });

  test('duplicate checkout request returns the original sale and deducts once',
      () async {
    final products = MockProductRepository();
    final transactions = MockTransactionRepository();
    final repository = MockPosRepository(
      productRepository: products,
      transactionRepository: transactions,
    );
    const request = CheckoutRequest(
      idempotencyKey: 'same-sale',
      items: [CartItem(product: sampleProduct, quantity: 2)],
      discountAmount: 0,
      taxRatePercent: 0,
      paymentMethod: PaymentMethod.card,
      amountTendered: 29,
      cashierName: 'Test cashier',
    );

    final first = await repository.submitTransaction(request);
    final retry = await repository.submitTransaction(request);
    final changedRequest = CheckoutRequest(
      idempotencyKey: request.idempotencyKey,
      items: const [CartItem(product: sampleProduct, quantity: 1)],
      discountAmount: 0,
      taxRatePercent: 0,
      paymentMethod: PaymentMethod.card,
      amountTendered: 29,
      cashierName: 'Test cashier',
    );

    expect(retry, equals(first));
    await expectLater(
      repository.submitTransaction(changedRequest),
      throwsA(isA<ConflictFailure>()),
    );
    expect(
        (await products.fetchProductById(sampleProduct.id)).stockQuantity, 40);
    expect(transactions.allRecords, hasLength(4));
    expect(first.items.single.lineTotal, first.grandTotal);
  });

  test('concurrent checkouts cannot oversell the last unit', () async {
    final products = MockProductRepository()
      ..adjustStockLocally(sampleProduct.id, -41);
    final transactions = MockTransactionRepository();
    final repository = MockPosRepository(
      productRepository: products,
      transactionRepository: transactions,
    );
    CheckoutRequest request(String key) => CheckoutRequest(
          idempotencyKey: key,
          items: const [CartItem(product: sampleProduct, quantity: 1)],
          discountAmount: 0,
          taxRatePercent: 0,
          paymentMethod: PaymentMethod.card,
          amountTendered: 14.5,
          cashierName: 'Test cashier',
        );

    final outcomes = await Future.wait<Object>([
      repository.submitTransaction(request('sale-a')),
      repository.submitTransaction(request('sale-b')),
    ].map((future) async {
      try {
        return await future;
      } catch (error) {
        return error;
      }
    }));

    expect(outcomes.whereType<TransactionRecord>(), hasLength(1));
    expect(outcomes.whereType<ConflictFailure>(), hasLength(1));
    expect(
        (await products.fetchProductById(sampleProduct.id)).stockQuantity, 0);
    expect(transactions.allRecords, hasLength(4));
  });

  test('controller blocks a second in-flight submit and records one sale',
      () async {
    final container = createTestContainer();
    addTearDown(container.dispose);
    final notifier = container.read(posControllerProvider.notifier);
    notifier.addProduct(sampleProduct);
    notifier.setPaymentMethod(PaymentMethod.card);

    final first = notifier.submitCheckout(amountTendered: 14.5);
    final duplicate = await notifier.submitCheckout(amountTendered: 14.5);
    final result = await first;

    expect(duplicate, isNull);
    expect(result, isNotNull);
    final products =
        container.read(productRepositoryProvider) as MockProductRepository;
    final transactions = container.read(transactionRepositoryProvider)
        as MockTransactionRepository;
    expect(
        (await products.fetchProductById(sampleProduct.id)).stockQuantity, 41);
    expect(transactions.allRecords, hasLength(4));
    expect(transactions.allRecords.first, equals(result));
  });

  test('unknown checkout result retries the same request without cart edits',
      () async {
    final products = MockProductRepository();
    final transactions = MockTransactionRepository();
    final retryRepository = _FailOncePosRepository(
      MockPosRepository(
        productRepository: products,
        transactionRepository: transactions,
      ),
    );
    final container = createTestContainer(posRepository: retryRepository);
    addTearDown(container.dispose);
    final notifier = container.read(posControllerProvider.notifier);
    notifier.addProduct(sampleProduct);
    notifier.setPaymentMethod(PaymentMethod.card);

    final failed = await notifier.submitCheckout(amountTendered: 14.5);
    expect(failed, isNull);
    expect(
      container.read(posControllerProvider).checkoutOutcomeUncertain,
      isTrue,
    );

    notifier.setPaymentMethod(PaymentMethod.cash);
    expect(container.read(posControllerProvider).paymentMethod,
        PaymentMethod.card);
    final result = await notifier.submitCheckout(amountTendered: 100);

    expect(result, isNotNull);
    expect(retryRepository.requests, hasLength(2));
    expect(
      retryRepository.requests[1].idempotencyKey,
      retryRepository.requests[0].idempotencyKey,
    );
    expect(retryRepository.requests[1].amountTendered, 14.5);
    expect(
        retryRepository.requests[1].items, retryRepository.requests[0].items);
    expect(
        (await products.fetchProductById(sampleProduct.id)).stockQuantity, 41);
    expect(transactions.allRecords, hasLength(4));
  });
}
