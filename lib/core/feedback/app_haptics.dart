import 'package:flutter/services.dart';

/// Named haptic moments so every screen uses the same feel. On the web these
/// map to `navigator.vibrate` where the browser supports it and are silently
/// ignored elsewhere.
abstract final class AppHaptics {
  /// Choosing a date, slot, visitor count or tab.
  static void selection() => HapticFeedback.selectionClick();

  /// Pull-to-refresh reached its trigger point.
  static void refresh() => HapticFeedback.lightImpact();

  /// A primary step was taken, such as Continue or Confirm.
  static void confirm() => HapticFeedback.mediumImpact();

  /// A pass was verified at the gate or a booking completed.
  static void success() => HapticFeedback.heavyImpact();

  /// Something was rejected, such as an invalid pass.
  static void warning() => HapticFeedback.vibrate();
}
