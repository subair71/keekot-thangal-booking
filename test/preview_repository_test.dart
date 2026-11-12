import 'package:flutter_test/flutter_test.dart';
import '../tool/preview/fixtures.dart';

void main() {
  test(
    'isolated booking remains available in My Bookings and can be cancelled',
    () async {
      final store = PreviewStore();
      store.auth.role('visitor');
      final repository = PreviewBookings(store);
      final day = store.config.dates().last;
      final slot = (await repository.availability(day)).slots.first;
      final hold = await repository.createHold(slot, 2, 'preview-review');
      final id = await repository.confirm(
        hold.id,
        'Review visitor',
        'Review address',
      );
      final bookings = await repository.bookings(store.auth.user!.id).first;
      final booking = bookings.singleWhere((b) => b.id == id);
      expect(booking.visitorName, 'Review visitor');
      expect(booking.visitorPhone, store.auth.user!.phone);
      expect(booking.visitors, 2);
      expect(booking.upcoming, true);
      await repository.cancel(id, 'Review cancellation');
      expect((await repository.booking(id).first)!.status, 'cancelled');
      await store.changes.close();
      await store.auth.changes.close();
    },
  );
}
