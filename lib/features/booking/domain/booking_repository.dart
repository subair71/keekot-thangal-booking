import 'booking_models.dart';

typedef BookingGrant = ({String token, Duration validFor});

abstract interface class BookingRepository {
  Future<BookingGrant> verifyPasscode(String passcode);
  Stream<BookingConfiguration> watchConfiguration();
  Stream<Set<String>> watchClosedDays();
  Future<Availability> availability(String day);
  Future<SlotHold?> activeHold();
  Future<SlotHold> createHold(
    VisitSlot slot,
    int visitors,
    String requestId, {
    String? bookingToken,
  });
  Future<void> releaseHold(String id);
  Future<String> confirm(
    String holdId,
    String name,
    String address, {
    String? visitorPhone,
    String? bookingToken,
  });
  Stream<List<VisitBooking>> bookings(String uid);
  Stream<VisitBooking?> booking(String id);
  Future<void> cancel(String id, String reason);
}
