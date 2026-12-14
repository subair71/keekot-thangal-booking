import 'dart:convert';

import '../../features/booking/domain/booking_models.dart';
import 'pass_cache_stub.dart'
    if (dart.library.js_interop) 'pass_cache_web.dart'
    as storage;

/// Keeps the visitor's upcoming passes on this device so the QR can still be
/// shown at the gate on a weak connection. Only confirmed, not-yet-ended
/// passes are kept, and the cache is cleared on sign-out.
abstract final class PassCache {
  static Map<String, Map<String, dynamic>> _read() {
    final raw = storage.readPassCache();
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final entry in decoded.entries)
          entry.key: Map<String, dynamic>.from(entry.value as Map),
      };
    } catch (_) {
      return {};
    }
  }

  static void _write(Map<String, Map<String, dynamic>> passes) {
    final now = DateTime.now().millisecondsSinceEpoch;
    passes.removeWhere(
      (_, pass) =>
          pass['status'] != 'confirmed' || (pass['endAt'] as num? ?? 0) < now,
    );
    storage.writePassCache(passes.isEmpty ? null : jsonEncode(passes));
  }

  static void save(VisitBooking booking) => saveAll([booking]);

  static void saveAll(Iterable<VisitBooking> bookings) {
    final passes = _read();
    var changed = false;
    for (final booking in bookings) {
      if (!booking.upcoming) {
        changed |= passes.remove(booking.id) != null;
        continue;
      }
      passes[booking.id] = booking.toCacheMap();
      changed = true;
    }
    if (changed) _write(passes);
  }

  /// Looks a pass up by booking id or by its public pass token.
  static VisitBooking? read(String id) {
    for (final pass in _read().values) {
      if (pass['bookingId'] == id || pass['passViewToken'] == id) {
        final booking = _decode(pass);
        if (booking != null && booking.upcoming) return booking;
      }
    }
    return null;
  }

  static List<VisitBooking> readAll() {
    final passes = <VisitBooking>[];
    for (final pass in _read().values) {
      final booking = _decode(pass);
      if (booking != null && booking.upcoming) passes.add(booking);
    }
    return passes..sort((a, b) => a.startAt.compareTo(b.startAt));
  }

  static void clear() => storage.writePassCache(null);

  static VisitBooking? _decode(Map<String, dynamic> pass) {
    try {
      return VisitBooking.fromMap(pass);
    } catch (_) {
      return null;
    }
  }
}
