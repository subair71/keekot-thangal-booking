import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'components.dart' show PageHeading, SurfaceCard, Emblem;
import '../localization/app_language.dart';

bool usesCupertino(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;

/// Both routes return their result through the navigator used by the caller.
Future<T?> showMaqamSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = false,
  bool showDragHandle = false,
  BoxConstraints? constraints,
  RouteSettings? routeSettings,
}) {
  if (!usesCupertino(context)) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: useRootNavigator,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: showDragHandle,
      backgroundColor: AppColors.ivory,
      constraints: constraints,
      routeSettings: routeSettings,
      builder: builder,
    );
  }
  return Navigator.of(context, rootNavigator: useRootNavigator).push(
    CupertinoSheetRoute<T>(
      settings: routeSettings,
      showDragHandle: showDragHandle,
      scrollableBuilder: (context, controller) => Material(
        color: AppColors.ivory,
        child: SafeArea(
          top: false,
          child: PrimaryScrollController(
            controller: controller,
            child: Builder(builder: builder),
          ),
        ),
      ),
    ),
  );
}

Future<DateTime?> _wheelPicker({
  required BuildContext context,
  required DateTime initial,
  required CupertinoDatePickerMode mode,
  DateTime? first,
  DateTime? last,
  SelectableDayPredicate? selectableDayPredicate,
  String? label,
}) {
  var selection = initial;
  return showCupertinoModalPopup<DateTime>(
    context: context,
    semanticsDismissible: true,
    builder: (context) {
      final strings = MaterialLocalizations.of(context);
      return CupertinoPopupSurface(
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (label != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(label),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(strings.cancelButtonLabel),
                  ),
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context, selection),
                    child: Text(strings.okButtonLabel),
                  ),
                ],
              ),
              Flexible(
                child: SizedBox(
                  height: 216,
                  child: CupertinoDatePicker(
                    mode: mode,
                    initialDateTime: initial,
                    minimumDate: first,
                    maximumDate: last,
                    minimumYear: first?.year ?? 1,
                    maximumYear: last?.year,
                    selectableDayPredicate: selectableDayPredicate,
                    onDateTimeChanged: (date) => selection = date,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Future<DateTime?> pickMaqamDate({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  SelectableDayPredicate? selectableDayPredicate,
}) {
  if (SanctuaryLayout.mobile(context) && !usesCupertino(context)) {
    var draft = initialDate;
    return showMaqamSheet<DateTime>(
      context: context,
      showDragHandle: true,
      builder: (sheet) {
        final strings = MaterialLocalizations.of(sheet);
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CalendarDatePicker(
                  initialDate: initialDate,
                  firstDate: firstDate,
                  lastDate: lastDate,
                  selectableDayPredicate: selectableDayPredicate,
                  onDateChanged: (value) => draft = value,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: OverflowBar(
                    alignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(sheet),
                        child: Text(strings.cancelButtonLabel),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(sheet, draft),
                        child: Text(strings.okButtonLabel),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  return usesCupertino(context)
      ? _wheelPicker(
          context: context,
          mode: CupertinoDatePickerMode.date,
          initial: DateUtils.dateOnly(initialDate),
          first: DateUtils.dateOnly(firstDate),
          last: DateUtils.dateOnly(lastDate),
          selectableDayPredicate: selectableDayPredicate,
        )
      : showDatePicker(
          context: context,
          initialDate: initialDate,
          firstDate: firstDate,
          lastDate: lastDate,
          selectableDayPredicate: selectableDayPredicate,
        );
}

Future<TimeOfDay?> pickMaqamTime({
  required BuildContext context,
  required TimeOfDay initialTime,
}) async {
  if (!usesCupertino(context)) {
    return showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );
  }
  final time = await _wheelPicker(
    context: context,
    initial: DateTime(2000, 1, 1, initialTime.hour, initialTime.minute),
    mode: CupertinoDatePickerMode.time,
  );
  return time == null ? null : TimeOfDay.fromDateTime(time);
}

Future<DateTimeRange?> pickMaqamDateRange({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
}) async {
  if (!usesCupertino(context)) {
    return showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }
  final strings = MaterialLocalizations.of(context);
  final start = await _wheelPicker(
    context: context,
    mode: CupertinoDatePickerMode.date,
    initial: firstDate,
    first: firstDate,
    last: lastDate,
    label: strings.dateRangeStartLabel,
  );
  if (start == null || !context.mounted) return null;
  final end = await _wheelPicker(
    context: context,
    mode: CupertinoDatePickerMode.date,
    initial: start,
    first: start,
    last: lastDate,
    label: strings.dateRangeEndLabel,
  );
  return end == null ? null : DateTimeRange(start: start, end: end);
}

/// Hosts a custom form or media player in a platform dialog surface.
class MaqamDialog extends StatelessWidget {
  const MaqamDialog({
    super.key,
    required this.child,
    required this.insetPadding,
    this.shape,
  });
  final Widget child;
  final EdgeInsets insetPadding;
  final ShapeBorder? shape;

  @override
  Widget build(BuildContext context) {
    if (!usesCupertino(context)) {
      return Dialog(
        insetPadding: insetPadding,
        shape: shape,
        backgroundColor: AppColors.ivory,
        child: child,
      );
    }
    return Padding(
      padding: MediaQuery.viewInsetsOf(context) + insetPadding,
      child: Center(
        child: CupertinoPopupSurface(
          child: Material(color: AppColors.ivory, child: child),
        ),
      ),
    );
  }
}

class MaqamSegments<T extends Object> extends StatelessWidget {
  const MaqamSegments({
    super.key,
    required this.children,
    required this.value,
    required this.onChanged,
  });
  final Map<T, Widget> children;
  final T value;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (usesCupertino(context)) {
      return CupertinoSlidingSegmentedControl<T>(
        groupValue: value,
        backgroundColor: HomeColors.selected,
        thumbColor: HomeColors.ivory,
        children: children,
        disabledChildren: onChanged == null ? children.keys.toSet() : <T>{},
        onValueChanged: (next) {
          if (next != null) onChanged?.call(next);
        },
      );
    }
    return SegmentedButton<T>(
      showSelectedIcon: false,
      segments: [
        for (final entry in children.entries)
          ButtonSegment(value: entry.key, label: entry.value),
      ],
      selected: {value},
      onSelectionChanged: onChanged == null
          ? null
          : (values) => onChanged!(values.first),
    );
  }
}

class MaqamAlertDialog extends StatelessWidget {
  const MaqamAlertDialog({
    super.key,
    this.icon,
    required this.title,
    required this.content,
    required this.actions,
    this.backgroundColor,
    this.scrollable = false,
    this.pageTitle,
    this.pageEyebrow,
    this.pageAccent = const Color(0xff273c50),
  });
  final Widget? icon;
  final Widget title, content;
  final List<ButtonStyleButton> actions;
  final Color? backgroundColor;
  final bool scrollable;
  final String? pageTitle, pageEyebrow;
  final Color pageAccent;

  @override
  Widget build(BuildContext context) {
    if (pageTitle != null && SanctuaryLayout.mobile(context)) {
      return Theme(
        data: mobileSanctuaryTheme(
          Theme.of(context),
          language: AppLanguage.of(context),
          accent: pageAccent,
        ),
        child: Dialog.fullscreen(
          child: Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Emblem(size: 32),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppText(
                            AppBrand.name,
                            style: TextStyle(
                              color: pageAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).closeButtonTooltip,
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(19),
                      children: [
                        PageHeading(pageTitle!, eyebrow: pageEyebrow),
                        SurfaceCard(child: content),
                        const SizedBox(height: 12),
                        for (final action in actions.reversed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: action,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (!usesCupertino(context)) {
      return AlertDialog(
        icon: icon,
        title: title,
        content: content,
        actions: actions,
        backgroundColor: backgroundColor,
        scrollable: scrollable,
      );
    }
    return CupertinoAlertDialog(
      title: title,
      // Form fields and list tiles still use the app's validation and theme.
      content: Material(type: MaterialType.transparency, child: content),
      actions: [
        for (final action in actions)
          CupertinoDialogAction(
            onPressed: action.onPressed,
            isDefaultAction: action is FilledButton,
            child: action.child!,
          ),
      ],
    );
  }
}
