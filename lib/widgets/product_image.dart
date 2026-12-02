import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

/// Displays a cached network product image with loading and fallback states.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.borderRadius = BorderRadius.zero,
  });

  final String imageUrl;
  final BoxFit fit;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    Widget buildFallback({bool isLoading = false}) {
      return Container(
        color: colors.primaryContainer.withValues(alpha: 0.35),
        alignment: Alignment.center,
        child: isLoading
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.primary,
                ),
              )
            : Icon(
                Icons.water_drop_outlined,
                size: 40,
                color: colors.primary.withValues(alpha: 0.7),
              ),
      );
    }

    final child = imageUrl.isEmpty
        ? buildFallback()
        : CachedNetworkImage(
            imageUrl: imageUrl,
            fit: fit,
            placeholder: (_, _) => buildFallback(isLoading: true),
            errorWidget: (_, _, _) => buildFallback(),
          );

    return ClipRRect(
      borderRadius: borderRadius,
      child: child,
    );
  }
}

