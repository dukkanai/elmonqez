import 'package:flutter/material.dart';

import '../theme/elmonqez_tokens.dart';

class AppPageContent extends StatelessWidget {
  const AppPageContent({
    super.key,
    required this.child,
    this.maxWidth = 960,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ?? EdgeInsets.zero,
          child: child,
        ),
      ),
    );
  }
}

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
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final resolvedHeight = height ?? 230;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(gradient: tokens.gradientPrimary),
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compactHero = resolvedHeight <= 180;
            final narrow = constraints.maxWidth < 430 || textScale > 1.12;
            final heroTopPadding =
                compactHero ? tokens.space3 : tokens.space4;
            final heroBottomPadding = narrow
                ? tokens.space4
                : compactHero
                ? tokens.space4
                : tokens.space8;
            final imageHeight = narrow
                ? (compactHero ? 72.0 : 88.0)
                : (compactHero ? 88.0 : 120.0);
            final titleSize = narrow
                ? (compactHero ? 22.0 : 24.0)
                : (compactHero ? 24.0 : 28.0);
            final subtitleSize = narrow ? 12.0 : (compactHero ? 12.0 : 13.0);
            final subtitleSpacing = compactHero ? 6.0 : 8.0;

            Widget titleBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        title,
                        maxLines: narrow ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: titleSize,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (trailing != null) ...<Widget>[
                      SizedBox(width: tokens.space2),
                      trailing!,
                    ],
                  ],
                ),
                if (subtitle != null) ...<Widget>[
                  SizedBox(height: subtitleSpacing),
                  Text(
                    subtitle!,
                    maxLines: narrow ? 3 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: subtitleSize,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            );

            final image = assetPath == null
                ? null
                : Image.asset(
                    assetPath!,
                    height: imageHeight,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox.shrink();
                    },
                  );

            final content = narrow
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      titleBlock,
                      if (image != null) ...<Widget>[
                        SizedBox(height: tokens.space3),
                        Align(alignment: Alignment.bottomLeft, child: image),
                      ],
                    ],
                  )
                : Row(
                    children: <Widget>[
                      if (image != null)
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: image,
                          ),
                        ),
                      Expanded(flex: 2, child: titleBlock),
                    ],
                  );

            return ConstrainedBox(
              constraints: BoxConstraints(minHeight: resolvedHeight),
              child: Padding(
                padding:
                    padding ??
                    EdgeInsets.fromLTRB(
                      tokens.space4,
                      heroTopPadding,
                      tokens.space4,
                      heroBottomPadding,
                    ),
                child: content,
              ),
            );
          },
        ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor ?? tokens.surface,
        borderRadius: BorderRadius.circular(radius ?? tokens.radiusLg),
        border: Border.all(color: borderColor ?? tokens.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.05),
            blurRadius: isDark ? 24 : 16,
            offset: Offset(0, isDark ? 8 : 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class AppAnswerOption extends StatelessWidget {
  const AppAnswerOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Widget label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final backgroundColor = selected ? tokens.primarySoft : tokens.surface2;
    final borderColor = selected
        ? tokens.primaryStrong
        : tokens.border.withValues(alpha: 0.9);
    final textColor = selected ? tokens.primaryStrong : tokens.text;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: tokens.space3,
            vertical: tokens.space3,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(tokens.radiusMd),
            border: Border.all(color: borderColor, width: selected ? 1.6 : 1),
          ),
          child: DefaultTextStyle.merge(
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(
                  color: textColor,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ) ??
                TextStyle(
                  color: textColor,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
            textAlign: TextAlign.center,
            child: label,
          ),
        ),
      ),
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
