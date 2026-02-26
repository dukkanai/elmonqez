import 'package:flutter/material.dart';

import '../theme/elmonqez_tokens.dart';

class AppGradientHero extends StatelessWidget {
  const AppGradientHero({
    super.key,
    required this.title,
    this.subtitle,
    this.assetPath,
    this.trailing,
    this.height,
    this.padding,
  });

  final String title;
  final String? subtitle;
  final String? assetPath;
  final Widget? trailing;
  final double? height;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final topPadding = MediaQuery.paddingOf(context).top;
    final resolvedHeight = height ?? 230;
    final compactHero = resolvedHeight <= 180;
    final heroTopPadding =
        topPadding + (compactHero ? tokens.space3 : tokens.space4);
    final heroBottomPadding = compactHero ? tokens.space4 : tokens.space8;
    final imageHeight = compactHero ? 88.0 : 120.0;
    final titleSize = compactHero ? 24.0 : 28.0;
    final subtitleSize = compactHero ? 12.0 : 13.0;
    final subtitleSpacing = compactHero ? 6.0 : 8.0;
    return Container(
      height: resolvedHeight + topPadding,
      width: double.infinity,
      padding:
          padding ??
          EdgeInsets.fromLTRB(
            tokens.space4,
            heroTopPadding,
            tokens.space4,
            heroBottomPadding,
          ),
      decoration: BoxDecoration(gradient: tokens.gradientPrimary),
      child: Row(
        children: <Widget>[
          if (assetPath != null)
            Expanded(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Image.asset(
                  assetPath!,
                  height: imageHeight,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: titleSize,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ),
                    ...?(trailing == null ? null : <Widget>[trailing!]),
                  ],
                ),
                if (subtitle != null) ...<Widget>[
                  SizedBox(height: subtitleSpacing),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: subtitleSize,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({
    super.key,
    required this.child,
    this.padding,
    this.radius,
    this.backgroundColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? radius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor ?? tokens.surface,
        borderRadius: BorderRadius.circular(radius ?? tokens.radiusLg),
        border: Border.all(color: borderColor ?? tokens.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class AppProgressBar extends StatelessWidget {
  const AppProgressBar({super.key, required this.value, this.height});

  final int value;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final normalized = value.clamp(0, 100) / 100.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height ?? tokens.progressHeight,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColoredBox(color: tokens.surface3),
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: normalized.toDouble(),
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: tokens.gradientPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
