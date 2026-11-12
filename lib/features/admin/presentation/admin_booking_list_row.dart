import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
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

  @override
  Widget build(BuildContext context) {
    final b = booking;

    final mobileCard = Padding(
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
              if (b.status == 'confirmed')
                PopupMenuButton<String>(
                  tooltip: tr(context, 'Booking actions'),
                  enabled: !busy,
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert, color: AppColors.emerald),
                  position: PopupMenuPosition.under,
                  constraints: const BoxConstraints(
                    minWidth: 220,
                    maxWidth: 280,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.outline),
                  ),
                  onSelected: onAction,
                  itemBuilder: (context) => [
                    for (final action in [
                      (
                        'completed',
                        'Mark attended',
                        Icons.check_circle_outline,
                      ),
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
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: () => context.go('/pass/${b.id}'),
          icon: const Icon(Icons.confirmation_number_outlined, size: 16),
          label: const AppText('View pass'),
        ),
        if (b.status == 'confirmed')
          OutlinedButton.icon(
            onPressed: busy ? null : () => onAction('completed'),
            icon: const Icon(Icons.check, size: 16),
            label: const AppText('Mark attended'),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 900 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.2) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              mobileCard,
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: actions,
              ),
            ],
          );
        }
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SizedBox(
                width: 54,
                child: AppText(
                  b.tokenLabel,
                  style: const TextStyle(
                    color: AppColors.goldText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.visitorName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      b.reference,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                    if (b.visitorAddress.isNotEmpty)
                      Text(
                        b.visitorAddress,
                        style: const TextStyle(fontSize: 11),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  b.visitorPhoneDisplay,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              Expanded(
                flex: 2,
                child: AppText(
                  b.timeLabel,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BookingStatus(b.status),
                    const SizedBox(height: 6),
                    AppText(
                      b.bookedByDisplay,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 200,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    actions,
                    if (b.status == 'confirmed')
                      PopupMenuButton<String>(
                        tooltip: tr(context, 'Booking actions'),
                        enabled: !busy,
                        onSelected: onAction,
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'noShow',
                            child: AppText('Mark no-show'),
                          ),
                          const PopupMenuItem(
                            value: 'cancelled',
                            child: AppText('Cancel booking'),
                          ),
                        ],
                        child: const Padding(
                          padding: EdgeInsets.all(10),
                          child: AppText('More actions'),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
        borderRadius: BorderRadius.circular(7),
      ),
      child: AppText(
        status.toUpperCase(),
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
