// // liquid_glass_fab_group.dart
// //
// // iOS 27-style Liquid Glass floating buttons for Flutter (works on Android).
// // Built on liquid_glass_renderer ^1.0.0-dev.2
// // Needs Flutter >= 3.47 with Impeller + Flutter GPU enabled (see AndroidManifest notes).
// //
// //   GlassFabGroup    one LiquidGlassLayer + one LiquidGlassBlendGroup, so all buttons
// //                    share ONE backdrop sample and melt into each other when close.
// //   GlassPillButton  one glass capsule: press-stretch, touch glow, rim glint, tap.
//
// import 'package:flutter/material.dart';
// import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
//
// /// Every look-and-feel knob in one place.
// abstract final class GlassFabStyle {
//   // Shape
//   static const double height = 56;
//   static const double radius = 28; // height / 2 = full capsule, like iOS
//
//   // Press feel (LiquidStretch)
//   static const double pressScale = 1.10; // grows while a finger is down
//   static const double stretch = 0.80; // how far the glass follows a drag
//   static const double resistance = 0.08; // rubber-band stiffness
//
//   // Material (LiquidGlassSettings / LiquidGlassAppearance)
//   static const double tintAmount =
//       0.0; // iOS 27 slider: 0 = Clear ... 1 = Tinted
//   static const double tintStrength =
//       0.35; // alpha applied to GlassFabGroup.tint
//   static const double highlight = 1.0; // rim glint, 1.0 = iOS 27 on an iPhone
//
//   // Touch glow (GlassGlow)
//   static const Color glow = Color(0x59FFFFFF);
//   static const double glowRadius = 1.2;
//
//   // Depth: glass shadows are cut out behind the translucent body
//   static const List<BoxShadow> shadows = [
//     BoxShadow(color: Color(0x24000000), offset: Offset(0, 6), blurRadius: 20),
//   ];
// }
//
// /// Wraps [GlassPillButton]s in a single glass layer + blend group.
// ///
// /// Buttons closer than [blend] logical pixels melt together like water drops
// /// (iOS 27 GlassEffectContainer). Use [spacing] > [blend] to keep them apart.
// class GlassFabGroup extends StatelessWidget {
//   const GlassFabGroup({
//     super.key,
//     required this.children,
//     this.tint,
//     this.spacing = 10,
//     this.blend = 24,
//     this.crossAxisAlignment = CrossAxisAlignment.end,
//   });
//
//   final List<Widget> children;
//
//   /// Optional glass colour (e.g. a poster accent). Its alpha is replaced by
//   /// [GlassFabStyle.tintStrength] so the glass stays see-through.
//   final Color? tint;
//
//   final double spacing;
//   final double blend;
//   final CrossAxisAlignment crossAxisAlignment;
//
//   @override
//   Widget build(BuildContext context) {
//     final brightness = Theme.of(context).brightness;
//     final tintColor = tint;
//
//     final settings = LiquidGlassSettings.ios27Regular(
//       brightness: brightness,
//       tintAmount: GlassFabStyle.tintAmount,
//     ).copyWith(highlight: GlassFabStyle.highlight);
//
//     final appearance = tintColor == null
//         ? LiquidGlassAppearance.ios27Regular(brightness: brightness)
//         : LiquidGlassAppearance.ios27Regular(
//             brightness: brightness,
//             tint: tintColor.withValues(alpha: GlassFabStyle.tintStrength),
//           );
//
//     // Keep this layer small: it should wrap only the buttons, never the screen.
//     return LiquidGlassLayer(
//       settings: settings,
//       defaultAppearance: appearance,
//       child: LiquidGlassBlendGroup(
//         blend: blend,
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: crossAxisAlignment,
//           spacing: spacing,
//           children: children,
//         ),
//       ),
//     );
//   }
// }
//
// /// One glass capsule. Must sit inside a [GlassFabGroup].
// ///
// /// [child] is usually `Row(mainAxisSize: MainAxisSize.min, children: [Icon, SizedBox, Text])`.
// /// Icons and text inherit the glass label colour, so don't set `color:` on them.
// class GlassPillButton extends StatelessWidget {
//   const GlassPillButton({
//     super.key,
//     required this.onPressed,
//     required this.child,
//   });
//
//   final VoidCallback onPressed;
//   final Widget child;
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     final labelColor =
//         isDark ? const Color(0xF2FFFFFF) : const Color(0xE6000000);
//
//     return LiquidStretch(
//       interactionScale: GlassFabStyle.pressScale,
//       stretch: GlassFabStyle.stretch,
//       resistance: GlassFabStyle.resistance,
//       child: LiquidGlass.grouped(
//         shape: const LiquidRoundedSuperellipse(
//           borderRadius: GlassFabStyle.radius,
//         ),
//         shadows: GlassFabStyle.shadows,
//         child: GlassGlowLayer(
//           child: GlassGlow(
//             glowColor: GlassFabStyle.glow,
//             glowRadius: GlassFabStyle.glowRadius,
//             child: Semantics(
//               button: true,
//               child: GestureDetector(
//                 behavior: HitTestBehavior.opaque,
//                 onTap: onPressed,
//                 child: IconTheme.merge(
//                   data: IconThemeData(color: labelColor, size: 24),
//                   child: DefaultTextStyle.merge(
//                     style: TextStyle(
//                       color: labelColor,
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       letterSpacing: -0.2,
//                     ),
//                     child: SizedBox(
//                       height: GlassFabStyle.height,
//                       child: Padding(
//                         padding: const EdgeInsets.symmetric(horizontal: 20),
//                         child: Center(widthFactor: 1, child: child),
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
