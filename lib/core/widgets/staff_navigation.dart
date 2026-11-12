import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bootstrap/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../features/authentication/domain/auth_repository.dart';
import '../localization/app_language.dart';

typedef StaffDestination = (String, String, IconData);

List<StaffDestination> staffDestinations(AppUser user) => [
  if (user.admin) ...[
    ('/admin', 'Dashboard', Icons.dashboard_outlined),
    ('/admin/bookings', 'Bookings', Icons.calendar_month_outlined),
  ],
  if (user.khadim) ...[
    ('/khadim', 'My visits', Icons.event_available_outlined),
    ('/khadim/availability', 'My availability', Icons.event_note_outlined),
  ],
  if (user.can('slots'))
    ('/admin/slots', 'Slots & closures', Icons.schedule_outlined),
  if (user.admin) ...[
    ('/admin/khadims', 'Khadim accounts', Icons.people_outline),
    ('/admin/assignments', 'Khadim Assignments', Icons.assignment_outlined),
    ('/admin/availability', 'Khadim availability', Icons.date_range_outlined),
    ('/admin/notices', 'Important visit notice', Icons.campaign_outlined),
  ],
  if (user.can('settings'))
    ('/admin/settings', 'Settings', Icons.settings_outlined),
  if (user.can('gate'))
    ('/admin/gate', 'Scan visitor pass', Icons.qr_code_scanner),
  if (user.canBookForVisitor)
    ('/book', 'Book for a visitor', Icons.person_add_alt),
];

class StaffSidebar extends ConsumerWidget {
  const StaffSidebar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    if (user == null) return const SizedBox.shrink();
    final path = GoRouterState.of(context).uri.path;
    return SizedBox(
      width: 236,
      child: Material(
        color: AppColors.forest,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 28, 16, 24),
                child: Row(
                  children: [
                    const Icon(Icons.person_outline, color: AppColors.ivory),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppText(
                        user.admin
                            ? 'Administrator'
                            : user.khadim
                            ? 'Khadim'
                            : 'Staff',
                        style: const TextStyle(
                          color: AppColors.ivory,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                color: AppColors.secondary,
                indent: 20,
                endIndent: 20,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final item in staffDestinations(user))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Semantics(
                          selected: path == item.$1,
                          child: ListTile(
                            key: ValueKey('staff-nav-${item.$1}'),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            tileColor: path == item.$1
                                ? AppColors.mintStrong
                                : null,
                            leading: Icon(
                              item.$3,
                              size: 21,
                              color: path == item.$1
                                  ? AppColors.emerald
                                  : AppColors.ivory,
                            ),
                            title: AppText(
                              item.$2,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: path == item.$1
                                    ? AppColors.emerald
                                    : AppColors.ivory,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            onTap: () => context.go(item.$1),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  user.maskedPhone,
                  style: const TextStyle(color: AppColors.ivory, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StaffRoleBar extends ConsumerWidget {
  const StaffRoleBar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    if (user == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.mint,
          borderRadius: BorderRadius.circular(8),
        ),
        child: PopupMenuButton<String>(
          tooltip: tr(context, 'Staff navigation'),
          onSelected: context.go,
          itemBuilder: (_) => [
            for (final item in staffDestinations(user))
              PopupMenuItem(
                value: item.$1,
                child: Row(
                  children: [
                    Icon(item.$3, size: 20),
                    const SizedBox(width: 12),
                    Flexible(child: AppText(item.$2)),
                  ],
                ),
              ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.person_outline, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: AppText(
                    user.admin
                        ? 'Administrator'
                        : user.khadim
                        ? 'Khadim'
                        : 'Staff',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.expand_more, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
