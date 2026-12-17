import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../errors/app_failure.dart';
import '../feedback/app_haptics.dart';
import 'premium.dart';

class Emblem extends StatelessWidget {
  const Emblem({super.key, this.size = 48});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Keekkott Bungalow Thibbu Nabi Society, Chavakkad logo',
    image: true,
    child: Image.asset(
      AppBrand.officialLogoImage,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
      width: size,
      height: size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
    ),
  );
}

/// Translate visible validation errors when switching language, preserving
/// controllers, focus and field values. Untouched fields remain untouched.
class LocalizedForm extends StatefulWidget {
  const LocalizedForm({super.key, required this.formKey, required this.child});
  final GlobalKey<FormState> formKey;
  final Widget child;
  @override
  State<LocalizedForm> createState() => _LocalizedFormState();
}

class _LocalizedFormState extends State<LocalizedForm> {
  String? language;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AppLanguage.of(context);
    if (language != null && next != language) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        for (final field
            in widget.formKey.currentState?.fields ??
                <FormFieldState<dynamic>>[]) {
          if (field.hasError) field.validate();
        }
      });
    }
    language = next;
  }

  @override
  Widget build(BuildContext context) =>
      Form(key: widget.formKey, child: widget.child);
}

class PageContainer extends StatelessWidget {
  const PageContainer({
    super.key,
    required this.child,
    this.width = 1280,
    this.padding,
    this.onRefresh,
  });
  final EdgeInsetsGeometry? padding;
  final Widget child;
  final double width;

  /// Enables pull-to-refresh when set.
  final Future<void> Function()? onRefresh;
  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context),
    child: _Refreshable(
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: onRefresh == null
            ? null
            : const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width),
            child: Padding(
              padding:
                  padding ??
                  EdgeInsets.symmetric(
                    horizontal: SanctuaryLayout.mobile(context)
                        ? SanctuaryLayout.pageMargin
                        : 32,
                    vertical: MediaQuery.sizeOf(context).width < 600 ? 20 : 36,
                  ),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Wraps a scroll view in a platform refresh indicator with a light haptic.
class _Refreshable extends StatelessWidget {
  const _Refreshable({required this.onRefresh, required this.child});
  final Future<void> Function()? onRefresh;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final refresh = onRefresh;
    if (refresh == null) return child;
    return RefreshIndicator.adaptive(
      color: SanctuaryPalette.primary,
      backgroundColor: SanctuaryPalette.surface,
      onRefresh: () {
        AppHaptics.refresh();
        return refresh();
      },
      child: child,
    );
  }
}

/// The page margins used by [PageContainer], with a lazy sliver viewport.
class SliverPageContainer extends StatelessWidget {
  const SliverPageContainer({
    super.key,
    required this.slivers,
    this.width = 1280,
    this.onRefresh,
  });
  final List<Widget> slivers;
  final double width;

  /// Enables pull-to-refresh when set.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final margin = SanctuaryLayout.mobile(context)
            ? SanctuaryLayout.pageMargin
            : 32.0;
        final outer =
            (constraints.maxWidth - width).clamp(0.0, double.infinity) / 2;
        return _Refreshable(
          onRefresh: onRefresh,
          child: CustomScrollView(
            physics: onRefresh == null
                ? null
                : const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: outer + margin,
                  vertical: MediaQuery.sizeOf(context).width < 600 ? 20 : 36,
                ),
                sliver: SliverMainAxisGroup(slivers: slivers),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.color,
    this.padding = 20,
    this.borderColor = AppColors.outline,
  });
  final Widget child;
  final Color? color;
  final Color borderColor;
  final double padding;

  static double _radius(BuildContext context) =>
      SanctuaryLayout.mobile(context) ? SanctuaryRadius.xl : SanctuaryRadius.lg;

  Color _line(BuildContext context) =>
      SanctuaryLayout.mobile(context) && borderColor == AppColors.outline
      ? SanctuaryPalette.hairline
      : borderColor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(_radius(context)),
      boxShadow: [
        if (!SanctuaryLayout.mobile(context))
          BoxShadow(
            color: AppColors.emerald.withValues(alpha: .045),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
      ],
    ),
    child: Material(
      color: color ?? AppColors.white,
      elevation: 0,
      // Premium redesign: phones use larger corners and the warm hairline.
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_radius(context)),
        side: BorderSide(color: _line(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(
          SanctuaryLayout.mobile(context) && padding == 20 ? 14 : padding,
        ),
        child: child,
      ),
    ),
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(
    this.title, {
    super.key,
    this.eyebrow,
    this.subtitle,
    this.compact = false,
  });
  final String title;
  final String? eyebrow, subtitle;

  /// Sheets keep a light heading so their controls stay in view.
  final bool compact;

  /// Premium redesign: on phones the heading is a deep header card in the
  /// workspace colour, with the last word of the title in gold.
  Widget _premium(BuildContext context) {
    final theme = Theme.of(context);
    final words = tr(context, title).split(' ');
    final lead = words.length > 1
        ? '${words.sublist(0, words.length - 1).join(' ')} '
        : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: _MaybeOnDark(
        dark: !compact,
        child: Material(
          color: compact
              ? Colors.transparent
              : premiumHeaderColor(theme.colorScheme.primary),
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: compact
                ? EdgeInsets.zero
                : const EdgeInsets.fromLTRB(20, 16, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null) ...[
                  AppText(
                    eyebrow!,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: compact
                          ? SanctuaryPalette.goldText
                          : SanctuaryPalette.accentTint,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Semantics(
                  header: true,
                  child: Text.rich(
                    TextSpan(
                      text: lead,
                      children: [
                        TextSpan(
                          text: words.last,
                          style: TextStyle(
                            color: compact
                                ? SanctuaryPalette.goldText
                                : SanctuaryPalette.accentTint,
                          ),
                        ),
                      ],
                    ),
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: compact
                          ? theme.colorScheme.primary
                          : SanctuaryPalette.ivory,
                      fontWeight: FontWeight.w700,
                      fontSize: 26,
                      height: 1.15,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  AppText(
                    subtitle!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: compact ? null : SanctuaryPalette.onDark,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobile = SanctuaryLayout.mobile(context);
    if (mobile) return _premium(context);
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          AppText(
            eyebrow!,
            uppercase: mobile,
            style: TextStyle(
              color: mobile
                  ? Theme.of(context).colorScheme.primary
                  : AppColors.goldText,
              fontSize: mobile ? 9 : 10,
              letterSpacing: mobile ? 1.8 : 1.3,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: mobile ? 6 : 10),
        ],
        Semantics(
          header: true,
          child: AppText(
            title,
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: mobile
                  ? Theme.of(context).colorScheme.primary
                  : AppColors.primary,
              fontSize: 32,
            ),
          ),
        ),
        if (subtitle != null) ...[
          SizedBox(height: mobile ? 6 : 10),
          AppText(
            subtitle!,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.muted,
              fontSize: mobile ? 12 : null,
            ),
          ),
        ],
      ],
    );
    return Padding(
      padding: EdgeInsets.only(bottom: mobile ? 16 : 24),
      child: heading,
    );
  }
}

/// Wraps at large text sizes instead of squeezing translated segmented labels.
class SanctuaryChoices<T extends Object> extends StatelessWidget {
  const SanctuaryChoices({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final Map<T, String> options;
  final T value;
  final ValueChanged<T>? onChanged;
  @override
  Widget build(BuildContext context) => MaqamSegments<T>(
    value: value,
    onChanged: onChanged == null
        ? null
        : (value) {
            AppHaptics.selection();
            onChanged!(value);
          },
    children: {
      for (final entry in options.entries) entry.key: AppText(entry.value),
    },
  );
}

class BookingProgress extends StatelessWidget {
  const BookingProgress({super.key, required this.current});
  final int current;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stacked =
          (SanctuaryLayout.mobile(context)
              ? (AppLanguage.of(context) == 'ml' || constraints.maxWidth < 260)
              : constraints.maxWidth < 520) ||
          MediaQuery.textScalerOf(context).scale(1) > 1.3;
      return Wrap(
        spacing: 12,
        runSpacing: 10,
        children: [
          for (final (index, label) in [
            'Choose your time',
            'Confirm your details',
          ].indexed)
            SizedBox(
              width: stacked
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 12) / 2,
              child: Semantics(
                excludeSemantics: true,
                label: AppLanguage.of(context) == 'ml'
                    ? 'ഘട്ടം ${index + 1}, ആകെ 2: ${tr(context, label)}'
                    : 'Step ${index + 1} of 2: ${tr(context, label)}',
                selected: current == index,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: current == index ? AppColors.white : AppColors.ivory,
                    border: Border.all(
                      color: current == index
                          ? SanctuaryPalette.accent
                          : SanctuaryPalette.hairline,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: index <= current
                              ? SanctuaryDecor.premiumDeep
                              : AppColors.cream,
                          shape: BoxShape.circle,
                        ),
                        child: index < current
                            ? const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: AppColors.white,
                              )
                            : Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: current == index
                                      ? SanctuaryPalette.accentTint
                                      : AppColors.muted,
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppText(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: current == index
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: current == index
                                ? AppColors.emerald
                                : AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(
    this.label, {
    super.key,
    this.danger = false,
    this.neutral = false,
  });
  final String label;
  final bool danger, neutral;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: danger
          ? AppColors.rose
          : neutral
          ? AppColors.cream
          : AppColors.mint,
      borderRadius: BorderRadius.circular(20),
    ),
    child: AppText(
      label,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: danger ? AppColors.error : AppColors.emerald,
      ),
    ),
  );
}

class InfoLine extends StatelessWidget {
  const InfoLine(this.icon, this.title, this.detail, {super.key});
  final IconData icon;
  final String title, detail;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: SanctuaryLayout.mobile(context)
              ? SanctuaryPalette.sandTint
              : AppColors.mint,
          borderRadius: BorderRadius.circular(
            SanctuaryLayout.mobile(context) ? 30 : 12,
          ),
        ),
        child: Icon(
          icon,
          color: SanctuaryLayout.mobile(context)
              ? SanctuaryPalette.goldText
              : AppColors.emerald,
          size: 22,
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            AppText(detail, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    ],
  );
}

class TwoColumn extends StatelessWidget {
  const TwoColumn({
    super.key,
    required this.main,
    required this.aside,
    this.breakpoint = 1000,
    this.asideFirstOnMobile = false,
  });
  final Widget main, aside;
  final double breakpoint;
  final bool asideFirstOnMobile;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) => size.maxWidth >= breakpoint
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: main),
              const SizedBox(width: 28),
              Expanded(flex: 4, child: aside),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: asideFirstOnMobile
                ? [aside, const SizedBox(height: 18), main]
                : [main, const SizedBox(height: 18), aside],
          ),
  );
}

class AsyncPanel<T> extends StatelessWidget {
  const AsyncPanel({
    super.key,
    required this.value,
    required this.builder,
    this.onRetry,
    this.loading,
  });
  final AsyncValue<T> value;
  final Widget Function(T) builder;
  final VoidCallback? onRetry;

  /// Shown instead of the spinner while loading, such as a skeleton.
  final Widget? loading;
  @override
  Widget build(BuildContext context) => value.when(
    data: builder,
    loading: () =>
        loading ??
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Column(
              children: [
                CircularProgressIndicator.adaptive(),
                SizedBox(height: 16),
                AppText('Loading…'),
              ],
            ),
          ),
        ),
    error: (e, _) => EmptyState(
      icon: Icons.cloud_off_outlined,
      title: e is AppFailure
          ? e.message
          : 'We could not load this information.',
      action: onRetry == null
          ? null
          : OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const AppText('Try again'),
            ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.detail,
    this.action,
    this.icon = Icons.event_available_outlined,
  });
  final String title;
  final String? detail;
  final Widget? action;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: SanctuaryPalette.sandTint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: SanctuaryPalette.goldText),
          ),
          const SizedBox(height: 18),
          AppText(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (detail != null) ...[
            const SizedBox(height: 12),
            AppText(detail!, textAlign: TextAlign.center),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    ),
  );
}

enum ToastKind { success, error, info }

/// The one way to show a short message, so success, error and info look the
/// same on every screen. [onAction] adds a button such as "Try again".
void showAppToast(
  BuildContext context,
  String message, {
  ToastKind kind = ToastKind.info,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      appToast(
        message,
        kind: kind,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
}

SnackBar appToast(
  String message, {
  ToastKind kind = ToastKind.info,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final (background, foreground, icon, iconColor, border) = switch (kind) {
    ToastKind.success => (
      SanctuaryPalette.primary,
      SanctuaryPalette.surface,
      Icons.check_circle_outline,
      SanctuaryPalette.accentLight,
      SanctuaryPalette.primary,
    ),
    ToastKind.error => (
      SanctuaryPalette.surface,
      SanctuaryPalette.danger,
      Icons.error_outline,
      SanctuaryPalette.danger,
      SanctuaryPalette.danger,
    ),
    ToastKind.info => (
      SanctuaryPalette.surface,
      SanctuaryPalette.ink,
      Icons.info_outline,
      SanctuaryPalette.primaryAlt,
      SanctuaryPalette.outline,
    ),
  };
  return SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: background,
    elevation: 3,
    duration: Duration(seconds: kind == ToastKind.error ? 6 : 4),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SanctuaryRadius.md),
      side: BorderSide(color: border.withValues(alpha: .5)),
    ),
    content: Row(
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: SanctuarySpacing.md),
        Expanded(
          child: AppText(
            message,
            style: TextStyle(color: foreground, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
    action: actionLabel == null || onAction == null
        ? null
        : SnackBarAction(
            label: actionLabel,
            textColor: kind == ToastKind.success
                ? SanctuaryPalette.accentLight
                : SanctuaryPalette.primary,
            onPressed: onAction,
          ),
  );
}

void showMessage(BuildContext context, String message) =>
    showAppToast(context, message);

void showSuccess(BuildContext context, String message) =>
    showAppToast(context, message, kind: ToastKind.success);

void showError(BuildContext context, String message) =>
    showAppToast(context, message, kind: ToastKind.error);
String failureMessage(Object e) => e is AppFailure
    ? e.message
    : 'We could not complete this request. Please try again.';
Future<bool> confirmDialog(
  BuildContext context,
  String title,
  String message, {
  String confirmLabel = 'Confirm',
}) async =>
    await showAdaptiveDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => MaqamAlertDialog(
        scrollable: true,
        title: AppText(title),
        content: AppText(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Keep booking'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: AppText(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;

/// Keeps a desktop sidebar within its own section. Tall panels and mobile
/// layouts stay in normal document flow so every control remains reachable.
class StickyAsideLayout extends StatefulWidget {
  const StickyAsideLayout({
    super.key,
    required this.main,
    required this.aside,
    this.asideWidth = 380,
  });
  final Widget main, aside;
  final double asideWidth;
  @override
  State<StickyAsideLayout> createState() => _StickyAsideLayoutState();
}

class _StickyAsideLayoutState extends State<StickyAsideLayout> {
  final _section = GlobalKey(), _panel = GlobalKey();
  @override
  Widget build(BuildContext context) {
    final position = Scrollable.maybeOf(context)?.position;
    Widget layout(double offset) => Row(
      key: _section,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: widget.main),
        const SizedBox(width: 28),
        Transform.translate(
          offset: Offset(0, offset),
          child: SizedBox(
            key: _panel,
            width: widget.asideWidth,
            child: widget.aside,
          ),
        ),
      ],
    );
    if (position == null) return layout(0);
    return AnimatedBuilder(
      animation: position,
      builder: (context, _) {
        final section = _section.currentContext?.findRenderObject();
        final panel = _panel.currentContext?.findRenderObject();
        var offset = 0.0;
        if (section is RenderBox &&
            panel is RenderBox &&
            section.hasSize &&
            panel.hasSize &&
            position.hasViewportDimension &&
            panel.size.height < position.viewportDimension - 40) {
          final viewport = RenderAbstractViewport.of(section);
          final top = section.localToGlobal(Offset.zero, ancestor: viewport).dy;
          final travel = section.size.height - panel.size.height;
          if (travel > 0) offset = (20 - top).clamp(0.0, travel);
        }
        return layout(offset);
      },
    );
  }
}

/// Two wrapping columns for short booking and profile facts on phones.
class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {super.key});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(
      vertical: SanctuaryLayout.mobile(context) ? 3 : 6,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: AppText(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 2,
          fit: FlexFit.tight,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: SanctuaryLayout.mobile(context) ? 12 : null,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MaybeOnDark extends StatelessWidget {
  const _MaybeOnDark({required this.dark, required this.child});
  final bool dark;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      dark ? PremiumOnDark(child: child) : child;
}
