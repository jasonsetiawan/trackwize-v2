import 'package:flutter/material.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/core/widgets/app_icons.dart';

/// An account's icon on its own colour (D21: icon + colour, no logos).
/// Round by default; pass [radius] for a rounded square.
class AccountBadge extends StatelessWidget {
  AccountBadge({
    required Account account,
    this.size = 32,
    this.radius,
    super.key,
  }) : iconKey = account.iconKey,
       colorValue = account.colorValue;

  /// A badge for an icon and colour not saved yet (the account form's
  /// preview).
  const AccountBadge.look({
    required this.iconKey,
    required this.colorValue,
    this.size = 32,
    this.radius,
    super.key,
  });

  final String iconKey;
  final int colorValue;
  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color(colorValue),
        shape: radius == null ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: radius == null ? null : BorderRadius.circular(radius!),
      ),
      child: Icon(iconFor(iconKey), size: size / 2, color: AppTheme.onAccount),
    );
  }
}
