import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/services/notification_service.dart';

void main() {
  group('parseNotificationPayload', () {
    test('payload lengkap menjadi kind dan entryId', () {
      expect(parseNotificationPayload('reminder|e-123'), ('reminder', 'e-123'));
      expect(parseNotificationPayload('auto_recorded|abc'), (
        'auto_recorded',
        'abc',
      ));
    });

    test('overdue_digest tanpa entryId menghasilkan null', () {
      expect(parseNotificationPayload('overdue_digest|'), (
        'overdue_digest',
        null,
      ));
      expect(parseNotificationPayload('overdue_digest'), (
        'overdue_digest',
        null,
      ));
    });

    test('payload kosong atau tidak valid diabaikan', () {
      expect(parseNotificationPayload(null), isNull);
      expect(parseNotificationPayload(''), isNull);
      expect(parseNotificationPayload('|e-1'), isNull);
    });
  });
}
