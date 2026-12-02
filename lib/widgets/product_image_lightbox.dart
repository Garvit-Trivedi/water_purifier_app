import 'package:material_ui/material_ui.dart';

import '../config/constants.dart';
import '../models/product.dart';
import 'product_image.dart';

/// Full-screen pinch-to-zoom lightbox opened from [ProductDetailScreen].
class ProductImageLightbox extends StatelessWidget {
  const ProductImageLightbox({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.lightboxBackground,
      appBar: AppBar(
        backgroundColor: AppPalette.lightboxBackground,
        foregroundColor: AppPalette.lightboxForeground,
        title: Text(
          product.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppPalette.lightboxForeground),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: AspectRatio(
              aspectRatio: 1,
              child: ProductImage(
                imageUrl: product.imageUrl,
                fit: BoxFit.contain,
                heroTag: 'product-image-${product.id}',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
