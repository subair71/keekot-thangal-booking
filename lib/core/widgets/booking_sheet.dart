import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../localization/app_language.dart';

/// Booking on phones happens in a real bottom sheet: the page stays visible
/// and dimmed behind it, the sheet rises from the bottom with a drag handle,
/// fits its content and never grows past 92% of the screen.
abstract final class BookingSheetStyle {
  static const radius = 28.0;
  static const barrier = SanctuaryDecor.sheetBarrier;
  static const maxHeightFactor = .92;
}

Future<T?> showBookingBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  RouteSettings? routeSettings,
  bool enableDrag = true,
  bool isDismissible = true,
}) {
  final theme = mobileSanctuaryTheme(
    Theme.of(context),
    language: AppLanguage.of(context),
  );
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: enableDrag,
    isDismissible: isDismissible,
    showDragHandle: false,
    elevation: 0,
    backgroundColor: SanctuaryPalette.ivory,
    barrierColor: BookingSheetStyle.barrier,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(BookingSheetStyle.radius),
      ),
    ),
    constraints: const BoxConstraints(maxWidth: 640),
    routeSettings: routeSettings,
    builder: (_) => Theme(
      data: theme,
      child: BookingSheetBody(child: Builder(builder: builder)),
    ),
  );
}

/// Handle, keyboard inset and height limit shared by every booking sheet.
class BookingSheetBody extends StatelessWidget {
  const BookingSheetBody({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: media.size.height * BookingSheetStyle.maxHeightFactor,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BookingSheetHandle(),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}

class BookingSheetHandle extends StatelessWidget {
  const BookingSheetHandle({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: SanctuaryPalette.handle,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    ),
  );
}

/// Title row for a booking sheet: step label, title and a close button.
class BookingSheetHeader extends StatelessWidget {
  const BookingSheetHeader({
    super.key,
    required this.title,
    this.step,
    this.onClose,
    this.closeKey,
    this.closeTooltip = 'Close',
  });

  final String title;
  final String? step;
  final VoidCallback? onClose;
  final Key? closeKey;
  final String closeTooltip;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    // The header stays pinned above the scrolling content, so very large
    // accessibility text is capped here to leave room for the form below.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.35,
      child: _header(context, type),
    );
  }

  Widget _header(BuildContext context, TextTheme type) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 8, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (step != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: AppText(
                      step!,
                      uppercase: true,
                      style: type.labelSmall?.copyWith(
                        fontSize: 10.5,
                        letterSpacing: 1.2,
                        color: SanctuaryPalette.goldText,
                      ),
                    ),
                  ),
                Semantics(
                  header: true,
                  child: AppText(
                    title,
                    style: type.headlineSmall?.copyWith(fontSize: 22),
                  ),
                ),
              ],
            ),
          ),
          if (onClose != null)
            IconButton(
              key: closeKey,
              tooltip: tr(context, closeTooltip),
              onPressed: onClose,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: SanctuaryPalette.hairline),
              ),
              icon: const Icon(Icons.close, size: 20),
            ),
        ],
      ),
    );
  }
}

/// Two-segment progress bar for the select → confirm booking flow.
class BookingSheetSteps extends StatelessWidget {
  const BookingSheetSteps({super.key, required this.current});
  final int current;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
    child: Row(
      children: [
        for (var i = 0; i < 2; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 4,
              decoration: BoxDecoration(
                color: i <= current
                    ? SanctuaryPalette.accent
                    : SanctuaryPalette.hairline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
