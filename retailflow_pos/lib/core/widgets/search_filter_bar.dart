import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'responsive_layout.dart';

class SearchFilterBar extends StatelessWidget {
  const SearchFilterBar({
    super.key,
    required this.searchHint,
    required this.onSearchChanged,
    this.controller,
    this.filterWidget,
    this.trailingAction,
  });

  final String searchHint;
  final ValueChanged<String> onSearchChanged;
  final TextEditingController? controller;
  final Widget? filterWidget;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    final searchField = TextField(
      controller: controller,
      onChanged: onSearchChanged,
      decoration: InputDecoration(
        hintText: searchHint,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: controller != null && controller!.text.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  controller!.clear();
                  onSearchChanged('');
                },
              )
            : null,
      ),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          searchField,
          if (filterWidget != null || trailingAction != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              children: [
                if (filterWidget != null) filterWidget!,
                if (trailingAction != null) trailingAction!,
              ],
            ),
          ],
        ],
      );
    }

    return Row(
      children: [
        Expanded(flex: 3, child: searchField),
        if (filterWidget != null) ...[
          const SizedBox(width: AppSpacing.sm),
          filterWidget!,
        ],
        if (trailingAction != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailingAction!,
        ],
      ],
    );
  }
}
