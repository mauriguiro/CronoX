import 'package:flutter_test/flutter_test.dart';
import 'package:cronox/models/lap_item.dart';

void main() {
  group('LapItem Unit Tests', () {
    test('formatDuration formats correctly', () {
      final d1 = Duration(hours: 1, minutes: 2, seconds: 3, milliseconds: 450);
      expect(LapItem.formatDuration(d1, showMilliseconds: true), '01:02:03.45');
      expect(LapItem.formatDuration(d1, showMilliseconds: false), '01:02:03');

      final d2 = Duration(minutes: 5, seconds: 9, milliseconds: 80);
      expect(LapItem.formatDuration(d2, showMilliseconds: true), '05:09.08');
      expect(LapItem.formatDuration(d2, showMilliseconds: false), '05:09');

      final d3 = Duration(days: 2, hours: 3, minutes: 4, seconds: 5, milliseconds: 600);
      expect(LapItem.formatDuration(d3, showMilliseconds: true), '2d 03:04:05.60');
      expect(LapItem.formatDuration(d3, showMilliseconds: false), '2d 03:04:05');
    });

    test('LapItem serialization and deserialization', () {
      final item = LapItem(
        number: 3,
        lapTime: const Duration(seconds: 45),
        totalTime: const Duration(minutes: 2, seconds: 15),
      );

      final json = item.toJson();
      final fromJson = LapItem.fromJson(json);

      expect(fromJson.number, 3);
      expect(fromJson.lapTime, const Duration(seconds: 45));
      expect(fromJson.totalTime, const Duration(minutes: 2, seconds: 15));
    });
  });
}
