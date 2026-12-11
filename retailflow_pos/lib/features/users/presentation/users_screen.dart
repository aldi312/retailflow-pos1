import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../shared/providers/core_providers.dart';
import '../../../shared/models/user_role.dart';
import '../application/user_controller.dart';
import '../domain/staff_user.dart';

class UsersScreen extends ConsumerWidget {
  const UsersScreen({super.key});

  Future<void> _openUserModal(
    BuildContext context,
    WidgetRef ref, {
    StaffUser? existing,
  }) async {
    final isApiMode = !ref.read(appConfigProvider).useMockData;
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: existing?.fullName ?? '',
    );
    final emailController = TextEditingController(text: existing?.email ?? '');
    final passwordController = TextEditingController();
    var role = existing?.role ?? UserRole.cashier;
    var status = existing?.status ?? UserStatus.active;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Add Staff User' : 'Edit Staff User'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    validator: (v) =>
                        Validators.requiredField(v, label: 'Full name'),
                    decoration: const InputDecoration(labelText: 'Full Name'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<UserRole>(
                    initialValue: role,
                    decoration: const InputDecoration(labelText: 'Role'),
                    items: UserRole.values
                        .where((r) =>
                            !isApiMode ||
                            existing != null ||
                            r != UserRole.ownerAdmin)
                        .map(
                          (r) => DropdownMenuItem(
                            value: r,
                            child: Text(r.displayName),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setModalState(() => role = value);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<UserStatus>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: UserStatus.values
                        .map(
                          (s) =>
                              DropdownMenuItem(value: s, child: Text(s.label)),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setModalState(() => status = value);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (isApiMode && existing != null)
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Password changes are not available in the current Django API.',
                      ),
                    ),
                  if (!(isApiMode && existing != null))
                    TextFormField(
                      controller: passwordController,
                      obscureText: true,
                      validator: existing == null
                          ? (value) {
                              final error = Validators.password(value);
                              if (error != null) return error;
                              if (isApiMode && (value?.length ?? 0) < 10) {
                                return 'Password must be at least 10 characters for the Django API.';
                              }
                              return null;
                            }
                          : (value) {
                              if (value != null &&
                                  value.isNotEmpty &&
                                  value.length < 6) {
                                return 'Password must be at least 6 characters.';
                              }
                              return null;
                            },
                      decoration: InputDecoration(
                        labelText: existing == null
                            ? 'Initial Password'
                            : 'New Password (optional)',
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              child: Text(existing == null ? 'Create User' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );

    if (saved != true || !context.mounted) return;
    final input = StaffUserInput(
      fullName: nameController.text,
      email: emailController.text,
      role: role,
      status: status,
      password:
          passwordController.text.isEmpty ? null : passwordController.text,
    );

    final notifier = ref.read(userControllerProvider.notifier);
    try {
      if (existing == null) {
        await notifier.createUser(input);
      } else {
        await notifier.updateUser(existing.id, input);
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(userControllerProvider);
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    return Padding(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Staff accounts & role presentation (authorization enforced by backend)',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              FilledButton.icon(
                onPressed: () => _openUserModal(context, ref),
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                label: const Text('Add User'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: usersAsync.when(
              loading: () =>
                  const LoadingView(message: 'Loading staff users...'),
              error: (err, _) => ErrorStateView(
                message: err.toString(),
                onRetry: () =>
                    ref.read(userControllerProvider.notifier).refresh(),
              ),
              data: (users) {
                if (users.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.people_outline_rounded,
                    title: 'No staff users',
                    description:
                        'Add your first cashier or inventory staff member.',
                  );
                }

                return ListView.separated(
                  itemCount: users.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return AppCard(
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.surfaceMuted,
                            foregroundColor: AppColors.primary,
                            child: Text(
                              user.fullName.isNotEmpty
                                  ? user.fullName[0].toUpperCase()
                                  : 'U',
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.fullName,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user.email,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    StatusBadge(
                                      label: user.role.displayName,
                                      tone: BadgeTone.info,
                                    ),
                                    StatusBadge(
                                      label: user.status.label,
                                      tone: user.status == UserStatus.active
                                          ? BadgeTone.success
                                          : BadgeTone.neutral,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit user',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () =>
                                _openUserModal(context, ref, existing: user),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
