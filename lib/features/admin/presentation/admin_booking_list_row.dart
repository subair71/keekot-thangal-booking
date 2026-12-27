import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../../../core/utils/visit_clock.dart';
import '../../booking/domain/booking_models.dart';

/// A compact booking record; actions stay with the booking they affect.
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

  Widget _actionMenu(BuildContext context) => PopupMenuButton<String>(
    tooltip: tr(context, 'Booking actions'),
    enabled: !busy,
    padding: EdgeInsets.zero,
    icon: const Icon(Icons.more_vert, color: AppColors.emerald),
    position: PopupMenuPosition.under,
    constraints: const BoxConstraints(minWidth: 220, maxWidth: 280),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SanctuaryRadius.md),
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
  );

  @override
  Widget build(BuildContext context) {
    final b = booking;
    if (SanctuaryLayout.mobile(context)) {
      return Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey(b.id),
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          leading: _VisitorInitial(b.visitorName),
          title: Text(
            b.visitorName,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${VisitClock.timeLabel(b.startTime)}  ·  ${b.reference}',
            style: const TextStyle(fontSize: 11),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BookingStatus(b.status),
              if (b.status == 'confirmed') _actionMenu(context),
            ],
          ),
          children: [
            _BookingDetail(
              icon: Icons.people_outline,
              text:
                  "${b.visitors} ${tr(context, b.visitors == 1 ? 'visitor' : 'visitors')}",
            ),
            _BookingDetail(
              icon: Icons.phone_outlined,
              label: 'Visitor phone number',
              text: b.visitorPhoneDisplay,
            ),
            if (b.visitorAddress.isNotEmpty)
              _BookingDetail(
                icon: Icons.home_outlined,
                label: 'Address',
                text: b.visitorAddress,
              ),
            if (b.bookedByDisplay.isNotEmpty)
              _BookingDetail(
                icon: Icons.support_agent,
                label: 'Booked by',
                text: b.bookedByDisplay,
              ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        b.visitorName,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AppText(
                        b.reference,
                        style: const TextStyle(
                          fontSize: 11,
                          height: 1.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _BookingStatus(b.status),
              if (b.status == 'confirmed') _actionMenu(context),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule_outlined,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: AppText(
                      b.timeLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.emerald,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: AppText(
                      '${b.visitors} ${b.visitors == 1 ? 'visitor' : 'visitors'}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 5),
          _BookingDetail(
            icon: Icons.phone_outlined,
            label: 'Visitor phone number',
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
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1),
            ),
            _BookingDetail(
              icon: Icons.support_agent,
              text:
                  '${tr(context, 'Booked by')}: ${tr(context, b.bookedByDisplay)}',
            ),
          ],
        ],
      ),
    );
  }
}

class _BookingDetail extends StatelessWidget {
  const _BookingDetail({required this.icon, required this.text, this.label});

  final IconData icon;
  final String text;
  final String? label;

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
          style: const TextStyle(
            fontSize: 13,
            height: 1.5,
            fontWeight: FontWeight.w400,
            color: AppColors.muted,
          ),
        ),
      ),
    ],
  );
}

class _BookingStatus extends StatelessWidget {
  const _BookingStatus(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    final warning = status == 'expired' || status == 'noShow';
    final cancelled = status == 'cancelled';
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * .28,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: cancelled
            ? AppColors.rose
            : warning
            ? AppColors.mintStrong
            : AppColors.mint,
        borderRadius: BorderRadius.circular(SanctuaryRadius.sm),
      ),
      child: AppText(
        StatusBadge.display(context, status),
        style: TextStyle(
          fontSize: 10,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: cancelled
              ? AppColors.error
              : warning
              ? AppColors.goldText
              : AppColors.emerald,
        ),
      ),
    );
  }
}

class _VisitorInitial extends StatelessWidget {
  const _VisitorInitial(this.name);
  final String name;
  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: SanctuaryPalette.adminTint,
      borderRadius: BorderRadius.circular(SanctuaryRadius.sm),
    ),
    child: Text(
      name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase(),
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        color: SanctuaryPalette.admin,
      ),
    ),
  );
}
