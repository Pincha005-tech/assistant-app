import 'package:flutter/material.dart';

import '../theme/nova_theme.dart';

class NovaCard extends StatelessWidget {
  const NovaCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: NovaColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: NovaColors.cardBorder),
      ),
      // Material transparent : les ListTile/Switch posés dans la carte peignent
      // leur fond et leurs effets au-dessus de la décoration.
      child: Material(type: MaterialType.transparency, child: child),
    );
    if (onTap == null) {
      return card;
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: card,
      ),
    );
  }
}
