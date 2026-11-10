import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../booking/domain/booking_models.dart';

/// A booking summary with details on demand; actions remain on the summary.
class AdminBookingListRow extends StatelessWidget {
  const AdminBookingListRow({
    super.key,
    required this.booking,
    required this.busy,
    required this.onAction,
  });

  final VisitBooking booking;
  final bool busy;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return ExpansionTile(
      // Remember expansion by booking when lazy rows are recycled or filtered.
      key: PageStorageKey('booking-details-${b.visitDate}-${b.id}'),
      tilePadding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: AppColors.secondary,
      collapsedIconColor: AppColors.secondary,
      textColor: AppColors.primary,
      collapsedTextColor: AppColors.primary,
      title: Row(
        children: [
          Expanded(
            child: AppText(
              b.visitorName,
              style: const TextStyle(
                fontSize: 16,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          if (b.status == 'confirmed')
            PopupMenuButton<String>(
              tooltip: tr(context, 'Booking actions'),
              enabled: !busy,
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.more_vert, color: AppColors.emerald),
              position: PopupMenuPosition.under,
              constraints: const BoxConstraints(minWidth: 220, maxWidth: 280),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.outline),
              ),
              onSelected: onAction,
              itemBuilder: (context) => [
                for (final action in [
                  ('completed', 'Mark attended', Icons.check_circle_outline),
                  ('noShow', 'Mark no-show', Icons.person_off_outlined),
                  ('cancelled', 'Cancel booking', Icons.cancel_outlined),
                ])
                  PopupMenuItem<String>(
                    value: action.$1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(
                            action.$3,
                            size: 20,
                            color: action.$1 == 'cancelled'
                                ? AppColors.error
                                : AppColors.emerald,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppText(
                              action.$2,
                              style: TextStyle(
                                fontSize: 14,
                                color: action.$1 == 'cancelled'
                                    ? AppColors.error
                                    : AppColors.emerald,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: b.status == 'cancelled'
                        ? AppColors.rose
                        : AppColors.mint,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: AppText(
                    b.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                      color: b.status == 'cancelled'
                          ? AppColors.error
                          : AppColors.emerald,
                    ),
                  ),
                ),
                AppText(
                  '${b.visitors} ${b.visitors == 1 ? 'visitor' : 'visitors'}',
                  style: const TextStyle(fontSize: 13, height: 1.5),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _BookingDetail(
              icon: Icons.schedule_outlined,
              text: b.timeLabel,
              emphasize: true,
            ),
          ],
        ),
      ),
      children: [
        const Divider(height: 20),
        AppText(
          b.reference,
          semanticsLabel: tr(context, 'Booking reference: ${b.reference}'),
          style: const TextStyle(
            fontSize: 11,
            height: 1.5,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        _BookingDetail(
          icon: Icons.phone_outlined,
          label: 'Visitor Phone Number',
          text: b.visitorPhoneDisplay,
        ),
        if (b.visitorAddress.isNotEmpty) ...[
          const SizedBox(height: 5),
          _BookingDetail(
            icon: Icons.home_outlined,
            label: 'Address',
            text: b.visitorAddress,
          ),
        ],
        if (b.bookedByDisplay.isNotEmpty) ...[
          const SizedBox(height: 5),
          _BookingDetail(
            icon: Icons.support_agent,
            text:
                '${tr(context, 'Booked by')}: ${tr(context, b.bookedByDisplay)}',
          ),
        ],
      ],
    );
  }
}

class _BookingDetail extends StatelessWidget {
  const _BookingDetail({
    required this.icon,
    required this.text,
    this.label,
    this.emphasize = false,
  });

  final IconData icon;
  final String text;
  final String? label;
  final bool emphasize;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(icon, size: 16, color: AppColors.secondary),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: AppText(
          text,
          semanticsLabel: label == null
              ? null
              : '${tr(context, label!)}: $text',
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            fontWeight: emphasize ? FontWeight.w600 : FontWeight.w400,
            color: emphasize ? AppColors.emerald : AppColors.muted,
          ),
        ),
      ),
    ],
  );
}
