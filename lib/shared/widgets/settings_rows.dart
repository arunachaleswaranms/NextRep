import 'package:flutter/material.dart';

import '../../app/theme/winter_text.dart';
import '../../app/theme/winter_tokens.dart';
import 'winter_focus_ring.dart';

/// One settings row (spec § 4.4): a title, an optional description and an
/// optional read-only status ("On · 21:00"), at least 48 dp high, read as
/// one control. Long text wraps; nothing is cut short.
///
/// [SettingsSwitchRow] and [SettingsNavRow] are the switch and navigation
/// forms. None of them changes a setting by itself: the caller owns the
/// value and what happens on a tap. Keyboard focus shows as the focus ring
/// ([WinterFocusRing]), not only Material's faint tint.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.description,
    this.status,
    this.leading,
    this.trailing,
    this.onTap,
    this.enabled = true,
  });

  final String title;
  final String? description;

  /// The current state in words.
  final String? status;
  final Widget? leading;
  final Widget? trailing;

  /// Null makes the row informational (not a button).
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => WinterFocusRing(
    builder: (context, focusNode, ring) => ListTile(
      focusNode: focusNode,
      shape: ring == null ? null : Border.fromBorderSide(ring),
      enabled: enabled,
      onTap: onTap,
      minTileHeight: WinterSizes.minTarget,
      leading: leading,
      trailing: trailing,
      title: _Title(title),
      subtitle: _subtitle(context, description, status),
    ),
  );
}

/// A settings row with a switch: the whole row toggles it, and it is
/// announced once, as a switch with its title and state.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.description,
    this.status,
  });

  final String title;
  final bool value;

  /// Null disables the switch (and the row).
  final ValueChanged<bool>? onChanged;
  final String? description;
  final String? status;

  // Merged: Flutter's SwitchListTile alone gives the row and its switch
  // separate nodes (the label on one, the state on the other).
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: WinterFocusRing(
      builder: (context, focusNode, ring) => SwitchListTile(
        focusNode: focusNode,
        shape: ring == null ? null : Border.fromBorderSide(ring),
        value: value,
        onChanged: onChanged,
        title: _Title(title),
        subtitle: _subtitle(context, description, status),
      ),
    ),
  );
}

/// A settings row that opens another screen: a chevron, and the status of
/// what it opens.
class SettingsNavRow extends StatelessWidget {
  const SettingsNavRow({
    super.key,
    required this.title,
    required this.onTap,
    this.description,
    this.status,
    this.leading,
  });

  final String title;

  /// Null disables the row.
  final VoidCallback? onTap;
  final String? description;
  final String? status;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => SettingsRow(
    title: title,
    description: description,
    status: status,
    leading: leading,
    onTap: onTap,
    enabled: onTap != null,
    trailing: const Icon(Icons.chevron_right_rounded),
  );
}

class _Title extends StatelessWidget {
  const _Title(this.title);

  final String title;

  @override
  Widget build(BuildContext context) =>
      Text(title, style: Theme.of(context).textTheme.titleMedium);
}

Widget? _subtitle(BuildContext context, String? description, String? status) {
  if (description == null && status == null) return null;
  final styles = context.winterText;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (description case final description?) Text(description),
      if (status case final status?)
        Padding(
          padding: EdgeInsets.only(
            top: description == null ? 0 : WinterSpacing.xxs,
          ),
          child: Text(
            status,
            style: styles.bodySecondary.copyWith(
              color: context.winter.accentSecondary,
            ),
          ),
        ),
    ],
  );
}
