import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:remo/movement_analyzer.dart';

void main() {
  test('Initial state and threshold validation', () {
    final analyzer = ImprovedMovementAnalyzer();
    expect(analyzer.totalStrokes, 0);
    expect(analyzer.strokesPerMinute, 0);
    expect(analyzer.isRecording, false);
    expect(analyzer.driveThreshold, 0.30);
    analyzer.updateThreshold(double.nan);
    expect(analyzer.driveThreshold, 0.30);
    analyzer.dispose();
  });

  test('Timestamped stream records, pauses and resets without platform sensors',
      () async {
    final events = StreamController<AccelerometerEvent>(sync: true);
    final analyzer = ImprovedMovementAnalyzer(events: events.stream);
    analyzer.startRecording();
    for (var i = 0; i < 1500; i++) {
      events.add(AccelerometerEvent(math.sin(2 * math.pi * 0.4 * i / 50), 0,
          9.81, DateTime(2026).add(Duration(milliseconds: i * 20))));
    }
    expect(analyzer.totalStrokes, greaterThan(8));
    expect(analyzer.strokesPerMinute, closeTo(24, 0.5));
    analyzer.stopRecording();
    expect(analyzer.strokesPerMinute, 0);
    expect(analyzer.isWorking, false);
    expect(analyzer.totalStrokes, greaterThan(8));
    analyzer.reset();
    expect(analyzer.totalStrokes, 0);
    expect(analyzer.averageStrokeRate, 0);
    expect(analyzer.isRecording, false);
    analyzer.dispose();
    await events.close();
  });
}
