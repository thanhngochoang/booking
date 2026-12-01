import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The app backdrop behind every screen (owner-approved art, 2026-12-01): a disco ball,
/// a glassy four-wing dragonfly and the big wings with the sound waves.
///
/// The art is three transparent layers (assets/brand/backdrop_*.svg), each anchored to a
/// screen edge and sized from the screen, so phones, tablets and landscape all keep the
/// layout without the art covering the content column in the middle. The theme sets the
/// canvas colour and each layer's strength: by day the disco ball is only a faint hint.
/// Decorative: hidden from screen readers and from hit testing.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, this.child});

  /// Content painted above the artwork.
  final Widget? child;

  static const ballAsset = 'assets/brand/backdrop_ball.svg';
  static const dragonflyAsset = 'assets/brand/backdrop_dragonfly.svg';
  static const bottomAsset = 'assets/brand/backdrop_wings_bottom.svg';
  static const wavesAsset = 'assets/brand/backdrop_waves.svg';

  /// Layer strengths (ball, dragonfly, bottom wings, waves): faint on purpose, so
  /// content may sit on top of any layer and keep its contrast (owner, 2026-12-01).
  static const darkStrength = (0.22, 0.45, 0.38, 0.45);
  static const lightStrength = (0.12, 0.4, 0.32, 0.4);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (ball, dragonfly, bottom, waves) = theme.brightness == Brightness.dark
        ? darkStrength
        : lightStrength;
    Widget layer(
      String asset,
      double opacity, {
      BoxFit fit = BoxFit.contain,
      Alignment align = Alignment.center,
    }) => Opacity(
      opacity: opacity,
      child: SvgPicture.asset(asset, fit: fit, alignment: align),
    );
    final art = IgnorePointer(
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final h = box.maxHeight;
            if (!w.isFinite || !h.isFinite) return const SizedBox.shrink();
            final shortest = math.min(w, h);
            // Disco ball hangs from the top edge, right of centre (art 76 x 104).
            final ballW = (shortest * 0.2).clamp(56.0, 120.0);
            // The dragonfly sits at the left edge, partly off screen (art 760 x 440);
            // it follows the shorter side too, so landscape does not blow it up.
            final flyW = math.min(w * 0.62, h * 0.6).clamp(160.0, 420.0);
            final flyH = flyW * 440 / 760;
            // Big wings (art 300 x 330) keep their proportions, anchored bottom right:
            // full width on phones, at most 62% of the height on wide screens.
            final scale = math.min(w / 300, h * 0.62 / 330);
            final bottomW = 300 * scale;
            final bottomH = 330 * scale;
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  right: w * 0.1,
                  top: 0,
                  width: ballW,
                  height: ballW * 104 / 76,
                  child: layer(ballAsset, ball),
                ),
                Positioned(
                  left: -flyW * 0.22,
                  top: h * 0.34 - flyH / 2,
                  width: flyW,
                  height: flyH,
                  child: Transform.rotate(
                    angle: -0.2,
                    child: layer(dragonflyAsset, dragonfly),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  width: bottomW,
                  height: bottomH,
                  child: layer(bottomAsset, bottom),
                ),
                // Sound waves across the whole width, at the height they cross the wings.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: bottomH * 0.34,
                  height: bottomH * 0.24,
                  child: layer(wavesAsset, waves, fit: BoxFit.fill),
                ),
              ],
            );
          },
        ),
      ),
    );
    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Stack(fit: StackFit.expand, children: [art, ?child]),
    );
  }
}
