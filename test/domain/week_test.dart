import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/core/week.dart';

void main() {
  group('Wochenlogik (Montag als Wochenbeginn)', () {
    test('startOfWeek liefert für jeden Wochentag denselben Montag', () {
      final monday = DateTime(2026, 10, 5);
      for (var i = 0; i < 7; i++) {
        expect(
          startOfWeek(DateTime(2026, 10, 5 + i, 23, 59)),
          monday,
          reason: 'Tag $i',
        );
      }
      expect(monday.weekday, DateTime.monday);
    });

    test('Sonntag gehört zur Woche, die am Montag davor begann', () {
      expect(startOfWeek(DateTime(2026, 10, 11)), DateTime(2026, 10, 5));
      expect(startOfWeek(DateTime(2026, 10, 12)), DateTime(2026, 10, 12));
    });

    test('weekDays liefert Montag bis Sonntag', () {
      final days = weekDays(DateTime(2026, 10, 7));
      expect(days.length, 7);
      expect(days.first.weekday, DateTime.monday);
      expect(days.last.weekday, DateTime.sunday);
      expect(days.first, DateTime(2026, 10, 5));
      expect(days.last, DateTime(2026, 10, 11));
    });

    test('Wochenwechsel über Monats- und Jahresgrenzen', () {
      expect(addWeeks(DateTime(2026, 10, 5), 1), DateTime(2026, 10, 12));
      expect(addWeeks(DateTime(2026, 10, 5), -1), DateTime(2026, 9, 28));
      expect(addWeeks(DateTime(2026, 12, 28), 1), DateTime(2027, 1, 4));
      expect(addWeeks(DateTime(2026, 10, 5), 52), DateTime(2027, 10, 4));
    });

    test('Sommerzeitwechsel verschiebt Wochenstart nicht', () {
      // Zeitumstellung Ende März/Oktober darf den Montag nicht verändern.
      final monday = DateTime(2026, 3, 23);
      final next = addWeeks(monday, 1);
      expect(next, DateTime(2026, 3, 30));
      expect(next.hour, 0);
      expect(weeksBetween(monday, DateTime(2026, 4, 6)), 2);
    });

    test('weeksBetween', () {
      expect(weeksBetween(DateTime(2026, 10, 5), DateTime(2026, 10, 12)), 1);
      expect(weeksBetween(DateTime(2026, 10, 12), DateTime(2026, 10, 5)), -1);
      expect(weeksBetween(DateTime(2026, 10, 6), DateTime(2026, 10, 9)), 0);
    });

    test('ISO-Kalenderwoche', () {
      expect(isoWeekNumber(DateTime(2026, 1, 1)), 1);
      expect(isoWeekNumber(DateTime(2026, 10, 6)), 41);
      expect(isoWeekNumber(DateTime(2024, 12, 30)), 1);
      expect(isoWeekYear(DateTime(2024, 12, 30)), 2025);
      expect(isoWeekNumber(DateTime(2021, 1, 3)), 53);
    });

    test('dateKey Rundreise und Validierung', () {
      expect(dateKey(DateTime(2026, 3, 5)), '2026-03-05');
      expect(parseDateKey('2026-03-05'), DateTime(2026, 3, 5));
      expect(tryParseDateKey('2026-13-01'), isNull);
      expect(tryParseDateKey('2026-02-30'), isNull);
      expect(tryParseDateKey('kaputt'), isNull);
      expect(() => parseDateKey('x'), throwsFormatException);
    });
  });
}
