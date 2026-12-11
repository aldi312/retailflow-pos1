import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_paths.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/providers/core_providers.dart';
import '../../categories/application/category_controller.dart';
import '../../categories/domain/category.dart';
import '../application/product_controller.dart';
import '../domain/product.dart';
import 'product_image_view.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.productId});

  final String? productId;

  bool get isEditing => productId != null;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _skuController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _stockController = TextEditingController(text: '0');
  final _thresholdController = TextEditingController(text: '10');
  final _descriptionController = TextEditingController();

  String? _selectedCategoryId;
  String? _existingImageUrl;
  PlatformFile? _selectedImage;
  ProductStatus _status = ProductStatus.active;
  bool _isSaving = false;
  bool _isPickingImage = false;
  bool _isUploadingImage = false;
  bool _removeExistingImage = false;
  bool _initialized = false;
  String? _createdProductId;

  static const _maxImageBytes = 5 * 1024 * 1024;

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _barcodeController.dispose();
    _sellingPriceController.dispose();
    _costPriceController.dispose();
    _stockController.dispose();
    _thresholdController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _populateFromProduct(Product product) {
    if (_initialized) return;
    _initialized = true;
    _nameController.text = product.name;
    _skuController.text = product.sku;
    _barcodeController.text = product.barcode;
    _sellingPriceController.text = product.sellingPrice.toStringAsFixed(2);
    _costPriceController.text = product.costPrice.toStringAsFixed(2);
    _stockController.text = product.stockQuantity.toString();
    _thresholdController.text = product.lowStockThreshold.toString();
    _descriptionController.text = product.description;
    _selectedCategoryId = product.categoryId;
    _existingImageUrl = product.imageUrl;
    _status = product.status;
  }

  Future<void> _pickImage() async {
    setState(() => _isPickingImage = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty || !mounted) return;

      final file = result.files.single;
      final extension = file.extension?.toLowerCase();
      if (!const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
        _showMessage('Choose a JPG, JPEG, PNG, or WebP image.');
        return;
      }
      if (file.size > _maxImageBytes) {
        _showMessage('Image must not exceed 5 MB.');
        return;
      }
      if (file.bytes == null) {
        _showMessage('The selected image could not be read. Choose it again.');
        return;
      }

      setState(() {
        _selectedImage = file;
        _removeExistingImage = false;
      });
    } catch (error) {
      _showMessage('Could not select image: $error');
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
      _removeExistingImage = _existingImageUrl != null;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit(
    List<Category> categories, {
    required bool isApiMode,
  }) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedCategoryId == null || _selectedCategoryId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a product category.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final category = categories.firstWhere(
        (c) => c.id == _selectedCategoryId,
        orElse: () => Category(id: _selectedCategoryId!, name: 'General'),
      );

      final input = ProductInput(
        name: _nameController.text,
        sku: _skuController.text,
        barcode: _barcodeController.text,
        categoryId: category.id,
        categoryName: category.name,
        sellingPrice: double.parse(_sellingPriceController.text.trim()),
        // Cost price is intentionally unavailable from the DRF API, so its
        // input is hidden in API mode and must not be parsed from an empty field.
        costPrice:
            isApiMode ? 0 : double.parse(_costPriceController.text.trim()),
        stockQuantity: int.parse(_stockController.text.trim()),
        lowStockThreshold: int.parse(_thresholdController.text.trim()),
        status: _status,
        description: _descriptionController.text,
      );

      final notifier = ref.read(productListControllerProvider.notifier);
      final productId = widget.productId ?? _createdProductId;
      late final String savedProductId;
      if (productId != null) {
        await notifier.updateProduct(productId, input);
        savedProductId = productId;
      } else {
        final created = await notifier.createProduct(input);
        savedProductId = created.id;
        _createdProductId = created.id;
      }

      if (isApiMode && _selectedImage != null) {
        final image = _selectedImage!;
        setState(() => _isUploadingImage = true);
        final updated = await notifier.uploadProductImage(
          savedProductId,
          image.bytes!,
          image.name,
        );
        _existingImageUrl = updated.imageUrl;
        _selectedImage = null;
        _removeExistingImage = false;
        setState(() => _isUploadingImage = false);
      } else if (isApiMode &&
          _removeExistingImage &&
          _existingImageUrl != null) {
        await notifier.deleteProductImage(savedProductId);
        _existingImageUrl = null;
        _removeExistingImage = false;
      }

      if (widget.isEditing) {
        ref.invalidate(productDetailProvider(widget.productId!));
      }

      if (!mounted) return;
      context.go(RoutePaths.products);
    } catch (e) {
      if (mounted) setState(() => _isUploadingImage = false);
      if (!mounted) return;
      _showMessage(e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoryControllerProvider);
    final isApiMode = !ref.watch(appConfigProvider).useMockData;
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    if (widget.isEditing) {
      final productAsync = ref.watch(productDetailProvider(widget.productId!));
      return productAsync.when(
        loading: () => const LoadingView(message: 'Loading product...'),
        error: (err, _) => ErrorStateView(message: err.toString()),
        data: (product) {
          _populateFromProduct(product);
          return _buildFormBody(context, categoriesAsync, isMobile, isApiMode);
        },
      );
    }

    return _buildFormBody(context, categoriesAsync, isMobile, isApiMode);
  }

  Widget _buildFormBody(
    BuildContext context,
    AsyncValue<List<Category>> categoriesAsync,
    bool isMobile,
    bool isApiMode,
  ) {
    final categories = categoriesAsync.valueOrNull ?? <Category>[];
    if (_selectedCategoryId == null && categories.isNotEmpty) {
      _selectedCategoryId = categories.first.id;
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.go(RoutePaths.products),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Back'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    widget.isEditing ? 'Edit Product' : 'Add Product',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildImageSection(context, isApiMode),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        controller: _nameController,
                        validator: (v) =>
                            Validators.requiredField(v, label: 'Product name'),
                        decoration: const InputDecoration(
                          labelText: 'Product Name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (isApiMode) ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusSm,
                            ),
                          ),
                          child: Text(
                            'Django currently stores SKU, name, category, selling price, and active status. Record stock in Inventory after creating a product. Barcode, cost price, description, and low-stock threshold are not available in the API yet.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      _ResponsivePair(
                        isMobile: isMobile,
                        first: TextFormField(
                          controller: _skuController,
                          validator: (v) =>
                              Validators.requiredField(v, label: 'SKU'),
                          decoration: const InputDecoration(labelText: 'SKU'),
                        ),
                        second: isApiMode
                            ? null
                            : TextFormField(
                                controller: _barcodeController,
                                decoration: const InputDecoration(
                                  labelText: 'Barcode (EAN / UPC)',
                                ),
                              ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _ResponsivePair(
                        isMobile: isMobile,
                        first: DropdownButtonFormField<String>(
                          key: ValueKey(
                            categories.any(
                              (c) => c.id == _selectedCategoryId,
                            )
                                ? _selectedCategoryId
                                : null,
                          ),
                          initialValue:
                              categories.any((c) => c.id == _selectedCategoryId)
                                  ? _selectedCategoryId
                                  : null,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: categories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Text(c.name),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _selectedCategoryId = value),
                        ),
                        second: DropdownButtonFormField<ProductStatus>(
                          initialValue: _status,
                          decoration: const InputDecoration(
                            labelText: 'Status',
                          ),
                          items: ProductStatus.values
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s.label),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _status = value);
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _ResponsivePair(
                        isMobile: isMobile,
                        first: TextFormField(
                          controller: _sellingPriceController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (v) => Validators.nonNegativeDecimal(
                            v,
                            label: 'Selling price',
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Selling Price',
                          ),
                        ),
                        second: isApiMode
                            ? null
                            : TextFormField(
                                controller: _costPriceController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                validator: (v) => Validators.nonNegativeDecimal(
                                  v,
                                  label: 'Cost price',
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Cost Price',
                                ),
                              ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (!isApiMode) ...[
                        _ResponsivePair(
                          isMobile: isMobile,
                          first: TextFormField(
                            controller: _stockController,
                            keyboardType: TextInputType.number,
                            validator: (v) => Validators.nonNegativeInt(
                              v,
                              label: 'Stock quantity',
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Stock Quantity',
                            ),
                          ),
                          second: TextFormField(
                            controller: _thresholdController,
                            keyboardType: TextInputType.number,
                            validator: (v) => Validators.nonNegativeInt(
                              v,
                              label: 'Low-stock threshold',
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Low-Stock Threshold',
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () => context.go(RoutePaths.products),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          FilledButton(
                            onPressed: _isSaving
                                ? null
                                : () => _submit(
                                      categories,
                                      isApiMode: isApiMode,
                                    ),
                            child: Text(
                              _isSaving
                                  ? 'Saving...'
                                  : (widget.isEditing
                                      ? 'Save Changes'
                                      : 'Create Product'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection(BuildContext context, bool isApiMode) {
    if (!isApiMode) {
      return Container(
        height: 110,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          'Product image upload is available in API mode.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }

    final selectedImage = _selectedImage;
    final imageUrl = _removeExistingImage ? null : _existingImageUrl;
    final hasImage = selectedImage != null || imageUrl != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProductImageView(
          width: double.infinity,
          height: 180,
          imageBytes: selectedImage?.bytes,
          imageUrl: selectedImage == null ? imageUrl : null,
          borderRadius: AppSpacing.radiusMd,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _isPickingImage || _isSaving ? null : _pickImage,
              icon: const Icon(Icons.upload_file_outlined, size: 18),
              label: Text(hasImage ? 'Replace Image' : 'Choose Image'),
            ),
            if (hasImage)
              TextButton.icon(
                onPressed: _isSaving ? null : _removeImage,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Remove Image'),
              ),
            if (_isPickingImage)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Optional. JPG, JPEG, PNG, or WebP, up to 5 MB.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (_isUploadingImage) ...[
          const SizedBox(height: AppSpacing.xs),
          const LinearProgressIndicator(),
          const SizedBox(height: AppSpacing.xxs),
          Text('Uploading image…',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _ResponsivePair extends StatelessWidget {
  const _ResponsivePair({
    required this.isMobile,
    required this.first,
    required this.second,
  });

  final bool isMobile;
  final Widget first;
  final Widget? second;

  @override
  Widget build(BuildContext context) {
    if (isMobile) {
      return Column(
        children: [
          first,
          if (second != null) ...[
            const SizedBox(height: AppSpacing.md),
            second!,
          ],
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        if (second != null) ...[
          const SizedBox(width: AppSpacing.md),
          Expanded(child: second!),
        ],
      ],
    );
  }
}
