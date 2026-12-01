import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The app backdrop behind every screen: the brand's dragonfly wings, a disco ball and a
/// sound wave (design-system/brand/background-*.svg, owner-approved 2026-12-01). The canvas
/// colour comes from the theme; the artwork is transparent and has a dark and a light version
/// (by day the disco ball is only a faint hint). Decorative: hidden from screen readers.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, this.child});

  /// Content painted above the artwork.
  final Widget? child;

  static const darkAsset = 'assets/brand/background-dark.svg';
  static const lightAsset = 'assets/brand/background-light.svg';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final art = IgnorePointer(
      child: ExcludeSemantics(
        child: SvgPicture.asset(
          dark ? darkAsset : lightAsset,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      ),
    );
    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Stack(fit: StackFit.expand, children: [art, ?child]),
    );
  }
}
