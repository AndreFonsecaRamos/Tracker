import 'package:flutter_test/flutter_test.dart';
import 'package:remo/heart_rate_controller.dart';

void main() {
  testWidgets('Only a valid measurement refreshes the five-second deadline',
      (tester) async {
    var now = DateTime.utc(2026);
    final hr = HeartRateController(clock: () => now);
    var notifications = 0;
    hr.addListener(() => notifications++);
    hr.acceptMeasurement([0, 125]);
    await tester.pump(const Duration(seconds: 4));
    now = now.add(const Duration(seconds: 4));
    hr.acceptMeasurement([1, 130, 0]);
    await tester.pump(const Duration(seconds: 2));
    now = now.add(const Duration(seconds: 2));
    expect(hr.heartRate, 130);
    hr.acceptMeasurement([1, 77]);
    now = now.add(const Duration(seconds: 3));
    // GPS can read before the timer callback runs on return from suspension.
    expect(hr.heartRate, 0);
    await tester.pump(const Duration(seconds: 3));
    expect(notifications, 3);
    hr.acceptMeasurement([0, 119]);
    expect(hr.heartRate, 119);
    hr.dispose();
    await tester.pump(const Duration(seconds: 6));
    expect(notifications, 4);
  });
}
