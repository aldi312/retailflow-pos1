import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

class ProductImageView extends StatelessWidget {
  const ProductImageView({
    super.key,
    required this.width,
    required this.height,
    this.imageUrl,
    this.imageBytes,
    this.borderRadius = 8,
  });

  final double width;
  final double height;
  final String? imageUrl;
  final Uint8List? imageBytes;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final bytes = imageBytes;
    final url = imageUrl;
    final Widget image;
    if (bytes != null) {
      image = Image.memory(
        bytes,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else if (url != null && url.isNotEmpty) {
      image = Image.network(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else {
      image = _placeholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: image,
      ),
    );
  }

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: AppColors.surfaceMuted,
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_outlined,
          size: 28,
          color: AppColors.textMuted,
        ),
      );
}
