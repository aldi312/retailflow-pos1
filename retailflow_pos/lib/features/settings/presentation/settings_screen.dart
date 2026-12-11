import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../shared/providers/core_providers.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../application/settings_controller.dart';
import '../domain/store_settings.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storeNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _currencyCodeController = TextEditingController();
  final _currencySymbolController = TextEditingController();
  final _taxLabelController = TextEditingController();
  final _taxRateController = TextEditingController();
  final _receiptHeaderController = TextEditingController();
  final _receiptFooterController = TextEditingController();

  bool _initialized = false;
  bool _isSaving = false;
  StoreSettings? _loadedSettings;

  @override
  void dispose() {
    _storeNameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _currencyCodeController.dispose();
    _currencySymbolController.dispose();
    _taxLabelController.dispose();
    _taxRateController.dispose();
    _receiptHeaderController.dispose();
    _receiptFooterController.dispose();
    super.dispose();
  }

  void _populate(StoreSettings settings) {
    if (_initialized && _loadedSettings == settings) return;
    _initialized = true;
    _loadedSettings = settings;
    _storeNameController.text = settings.storeName;
    _addressController.text = settings.address;
    _phoneController.text = settings.phone;
    _emailController.text = settings.email;
    _currencyCodeController.text = settings.currencyCode;
    _currencySymbolController.text = settings.currencySymbol;
    _taxLabelController.text = settings.taxLabel;
    _taxRateController.text = settings.taxRatePercent.toString();
    _receiptHeaderController.text = settings.receiptHeader;
    _receiptFooterController.text = settings.receiptFooter;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    try {
      final updated = StoreSettings(
        storeName: _storeNameController.text.trim(),
        address: _addressController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        currencyCode: _currencyCodeController.text.trim().toUpperCase(),
        currencySymbol: _currencySymbolController.text.trim(),
        taxRatePercent: double.parse(_taxRateController.text.trim()),
        taxLabel: _taxLabelController.text.trim(),
        receiptHeader: _receiptHeaderController.text.trim(),
        receiptFooter: _receiptFooterController.text.trim(),
      );
      await ref.read(settingsControllerProvider.notifier).save(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Store settings updated.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsControllerProvider);
    final isApiMode = !ref.watch(appConfigProvider).useMockData;
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    return settingsAsync.when(
      loading: () => const LoadingView(message: 'Loading store settings...'),
      error: (err, _) => ErrorStateView(
        message: err.toString(),
        onRetry: () => ref.read(settingsControllerProvider.notifier).refresh(),
      ),
      data: (settings) {
        _populate(settings);
        return SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Store Profile',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _storeNameController,
                            validator: (v) => Validators.requiredField(
                              v,
                              label: 'Store name',
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Store Name',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _addressController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Store Address',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _Pair(
                            isMobile: isMobile,
                            first: TextFormField(
                              controller: _phoneController,
                              decoration: const InputDecoration(
                                labelText: 'Contact Phone',
                              ),
                            ),
                            second: TextFormField(
                              controller: _emailController,
                              validator: (value) {
                                if (isApiMode &&
                                    (value == null || value.trim().isEmpty)) {
                                  return null;
                                }
                                return Validators.email(value);
                              },
                              decoration: const InputDecoration(
                                labelText: 'Contact Email',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (isApiMode) ...[
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tax Configuration',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _taxRateController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              validator: (value) {
                                final message = Validators.nonNegativeDecimal(
                                  value,
                                  label: 'Tax rate %',
                                );
                                if (message != null) return message;
                                final rate = double.tryParse(value!.trim())!;
                                return rate > 100
                                    ? 'Tax rate must not exceed 100%.'
                                    : null;
                              },
                              decoration: const InputDecoration(
                                labelText: 'Tax Rate (%)',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Currency & Tax Configuration',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _Pair(
                              isMobile: isMobile,
                              first: TextFormField(
                                controller: _currencyCodeController,
                                validator: (v) => Validators.requiredField(
                                  v,
                                  label: 'Currency code',
                                ),
                                decoration: const InputDecoration(
                                  labelText:
                                      'Currency Code (e.g., USD, EUR, IDR)',
                                ),
                              ),
                              second: TextFormField(
                                controller: _currencySymbolController,
                                validator: (v) => Validators.requiredField(
                                  v,
                                  label: 'Currency symbol',
                                ),
                                decoration: const InputDecoration(
                                  labelText:
                                      r'Currency Symbol (e.g., $, €, Rp)',
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _Pair(
                              isMobile: isMobile,
                              first: TextFormField(
                                controller: _taxLabelController,
                                validator: (v) => Validators.requiredField(
                                  v,
                                  label: 'Tax label',
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Tax Label (e.g., Sales Tax, VAT)',
                                ),
                              ),
                              second: TextFormField(
                                controller: _taxRateController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                validator: (v) => Validators.nonNegativeDecimal(
                                  v,
                                  label: 'Tax rate %',
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Tax Rate (%)',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Receipt Settings',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _receiptHeaderController,
                              decoration: const InputDecoration(
                                labelText: 'Receipt Header Note',
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _receiptFooterController,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Receipt Footer / Return Policy',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: _isSaving ? null : _save,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: Text(_isSaving ? 'Saving...' : 'Save Settings'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Pair extends StatelessWidget {
  const _Pair({
    required this.isMobile,
    required this.first,
    required this.second,
  });

  final bool isMobile;
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    if (isMobile) {
      return Column(
        children: [
          first,
          const SizedBox(height: AppSpacing.md),
          second,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: second),
      ],
    );
  }
}
