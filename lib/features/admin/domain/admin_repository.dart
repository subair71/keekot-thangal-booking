import '../../notifications/domain/home_notice.dart';
import '../../booking/domain/booking_models.dart';

import 'visitor_history_entry.dart';

typedef SavedBookingPasscode = ({String? passcode, Duration validFor});

abstract interface class AdminRepository {
  Future<Map<String, int>> dashboard();
  Stream<List<VisitBooking>> bookingsForDate(String date);
  Future<List<VisitBooking>> exportBookingsForDate(String date);
  Future<List<VisitorHistoryEntry>> visitorHistory(String visitorPhone);
  Future<void> updateSlots(Map<String, dynamic> change);
  Future<void> setDateHours(Map<String, dynamic> change);
  Future<void> updateSettings(Map<String, dynamic> settings);
  Future<SavedBookingPasscode?> getDailyPasscode();
  Future<void> setDailyPasscode(String passcode);
  Future<void> publishHomeNotice(HomeNotice notice);
  Future<void> hideHomeNotice();
  Future<void> setBookingStatus(String id, String status);
  Future<Map<String, dynamic>> validatePass(String token, bool checkIn);
}
