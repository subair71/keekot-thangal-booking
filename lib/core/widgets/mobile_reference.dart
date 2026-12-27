import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../localization/app_language.dart';
import 'components.dart';
import 'premium.dart';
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
          shape: BoxShape.circle,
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
  // Premium redesign: a soft rounded panel with the icon in a circle, in
  // place of the old left accent bar.
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: warning ? SanctuaryPalette.warningTint : SanctuaryPalette.infoTint,
      borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 18,
            color: warning
                ? SanctuaryPalette.warningInk
                : SanctuaryPalette.infoInk,
          ),
        ),
        const SizedBox(width: 12),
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
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: SanctuaryPalette.sandTint,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 28, color: SanctuaryPalette.goldText),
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
    final deep = premiumHeaderColor(theme.colorScheme.primary);
    return SurfaceCard(
      color: deep,
      borderColor: deep,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  eyebrow,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: SanctuaryPalette.accentTint,
                  ),
                ),
                const SizedBox(height: 5),
                Semantics(
                  header: true,
                  child: AppText(
                    title,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: SanctuaryPalette.ivory,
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
