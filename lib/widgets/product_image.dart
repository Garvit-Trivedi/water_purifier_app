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

  bool get _hasValidHttpUrl {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        uri.hasAuthority &&
        (uri.scheme == 'http' || uri.scheme == 'https');
  }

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

    final child = !_hasValidHttpUrl
        ? buildFallback()
        : CachedNetworkImage(
            imageUrl: imageUrl.trim(),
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
