import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../localization/app_language.dart';
import 'components.dart';
import '../../app/theme/sanctuary_tokens.dart';

class MobileInfoRow extends StatelessWidget {
  const MobileInfoRow(
    this.icon,
    this.title, {
    super.key,
    this.detail,
    this.onTap,
    this.trailing,
  });
  final IconData icon;
  final String title;
  final String? detail;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.primary;
    return ListTile(
      onTap: onTap,
      minTileHeight: detail == null ? 48 : 57,
      minVerticalPadding: 6,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      horizontalTitleGap: 10,
      minLeadingWidth: 35,
      leading: Container(
        width: 35,
        height: 35,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ink.withValues(alpha: .085),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: ink),
      ),
      title: AppText(
        title,
        style: const TextStyle(
          fontSize: 13,
          height: 1.35,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: detail == null
          ? null
          : AppText(
              detail!,
              style: const TextStyle(
                fontSize: 11,
                height: 1.4,
                color: SanctuaryPalette.muted,
              ),
            ),
      trailing:
          trailing ??
          (onTap == null ? null : const Icon(Icons.chevron_right, size: 16)),
    );
  }
}

class MobileCallout extends StatelessWidget {
  const MobileCallout(
    this.title,
    this.detail, {
    super.key,
    this.icon = Icons.info_outline,
    this.warning = false,
  });
  final String title, detail;
  final IconData icon;
  final bool warning;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: warning ? SanctuaryPalette.warningTint : SanctuaryPalette.infoTint,
      border: Border(
        left: BorderSide(
          color: warning
              ? SanctuaryPalette.warningLine
              : SanctuaryPalette.infoLine,
          width: 3,
        ),
      ),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 17,
          color: warning
              ? SanctuaryPalette.warningInk
              : SanctuaryPalette.infoInk,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 3),
              AppText(detail, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    ),
  );
}

class MobileLoginMark extends StatelessWidget {
  const MobileLoginMark(this.icon, {super.key});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Center(
      child: Container(
        width: 60,
        height: 60,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(
          icon,
          size: 29,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    ),
  );
}

class MobileFieldLabel extends StatelessWidget {
  const MobileFieldLabel(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: AppText(
      label,
      style: const TextStyle(
        fontSize: 11.5,
        height: 1.35,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class MobileSummaryCard extends StatelessWidget {
  const MobileSummaryCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.detail,
    this.action,
  });
  final String eyebrow, title, detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SurfaceCard(
      color: theme.colorScheme.primary,
      borderColor: theme.colorScheme.primary,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  eyebrow,
                  uppercase: true,
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.7,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Semantics(
                  header: true,
                  child: AppText(
                    title,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontSize: 30,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                AppText(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SanctuaryPalette.infoTint,
                  ),
                ),
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// One staff entrance with a role switch between Khadim and Administration.
class StaffRoleSwitch extends StatelessWidget {
  const StaffRoleSwitch({super.key, required this.admin});
  final bool admin;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: SegmentedButton<bool>(
      key: const Key('staff-role-switch'),
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: false,
          icon: Icon(Icons.badge_outlined, size: 18),
          label: AppText('Khadim'),
        ),
        ButtonSegment(
          value: true,
          icon: Icon(Icons.admin_panel_settings_outlined, size: 18),
          label: AppText('Administration'),
        ),
      ],
      selected: {admin},
      onSelectionChanged: (value) =>
          context.go(value.first ? '/admin/login' : '/khadim/login'),
    ),
  );
}
