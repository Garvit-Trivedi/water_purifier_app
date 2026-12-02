import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

/// Displays a cached network product image with an animated shimmer placeholder,
/// fallback icon, and optional [Hero] transition tag.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.borderRadius = BorderRadius.zero,
    this.heroTag,
  });

  final String imageUrl;
  final BoxFit fit;
  final BorderRadius borderRadius;
  final String? heroTag;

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

    Widget buildFallback({required IconData icon, Color? iconColor}) {
      return Container(
        color: colors.primaryContainer.withValues(alpha: 0.35),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 40,
          color: iconColor ?? colors.primary.withValues(alpha: 0.7),
        ),
      );
    }

    final child = !_hasValidHttpUrl
        ? buildFallback(icon: Icons.water_drop_outlined)
        : CachedNetworkImage(
            imageUrl: imageUrl.trim(),
            fit: fit,
            placeholder: (_, _) => const _ShimmerPlaceholder(),
            errorWidget: (_, _, _) => buildFallback(
              icon: Icons.broken_image_outlined,
              iconColor: colors.error.withValues(alpha: 0.8),
            ),
          );

    final clipped = ClipRRect(
      borderRadius: borderRadius,
      child: child,
    );

    if (heroTag == null) return clipped;
    return Hero(tag: heroTag!, child: clipped);
  }
}

/// Lightweight animated shimmer box displayed while [CachedNetworkImage] loads.
class _ShimmerPlaceholder extends StatefulWidget {
  const _ShimmerPlaceholder();

  @override
  State<_ShimmerPlaceholder> createState() => _ShimmerPlaceholderState();
}

class _ShimmerPlaceholderState extends State<_ShimmerPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final baseColor = colors.surfaceContainerHighest;
    final highlightColor = colors.surfaceContainerLowest;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final slide = (_controller.value * 2) - 1;
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(slide - 1, -0.3),
              end: Alignment(slide + 1, 0.3),
              colors: [baseColor, highlightColor, baseColor],
            ),
          ),
        );
      },
    );
  }
}
