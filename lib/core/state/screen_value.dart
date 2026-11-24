import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A value scoped to one mounted form, dialog, or card. Store the provider as
/// a final field so two instances can be edited independently. Riverpod drops
/// its state when the last widget stops listening.
NotifierProvider<ScreenValue<T>, T> screenValue<T>(T initial) =>
    NotifierProvider.autoDispose<ScreenValue<T>, T>(() => ScreenValue(initial));

class ScreenValue<T> extends Notifier<T> {
  ScreenValue(this.initial);
  final T initial;
  @override
  T build() => initial;
  void set(T value) => state = value;
}
