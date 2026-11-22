import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:remo/stroke_detector.dart';

void feed(StrokeDetector d,
    {double spm = 24,
    int hz = 50,
    int seconds = 60,
    int offset = 0,
    double angle = 0,
    bool verticalOnly = false,
    double noise = 0}) {
  for (var i = 0; i < seconds * hz; i++) {
    final t = i / hz;
    final a = math.sin(2 * math.pi * spm / 60 * t);
    final n = noise * math.sin(2 * math.pi * 9 * t);
    d.addSample(
        verticalOnly ? 0 : a * math.cos(angle) + n,
        verticalOnly ? 0 : a * math.sin(angle),
        9.81 + (verticalOnly ? a : 0),
        DateTime(2026).add(
            Duration(microseconds: offset * 1000000 + (t * 1000000).round())));
  }
}

void main() {
  test('Startup and restart count strokes before publishing cadence', () {
    final d = StrokeDetector();
    for (final offset in [0, 30]) {
      final before = d.totalStrokes;
      for (var i = 0; i < 700; i++) {
        final t = i / 50;
        if (d.addSample(math.sin(2 * math.pi * t / 3), 0, 9.81,
            DateTime(2026).add(Duration(milliseconds: offset * 1000 + i * 20)))) {
          expect(d.strokesPerMinute,
              d.totalStrokes - before < 4 ? isZero : closeTo(20, 1));
        }
      }
      expect(d.totalStrokes - before, greaterThanOrEqualTo(4));
    }
  });

  for (final hz in [25, 50, 100]) {
    for (final spm in [12.0, 20.0, 30.0, 40.0, 48.0, 54.0, 60.0]) {
      test('$spm SPM at $hz Hz retains signed horizontal movement', () {
        final d = StrokeDetector();
        feed(d, spm: spm, hz: hz);
        expect(d.strokesPerMinute, closeTo(spm, 0.7));
        expect(d.averageStrokeRate, closeTo(spm, 0.7));
        expect(d.totalStrokes, closeTo(spm, 4));
      });
    }
  }
  for (final angle in [0.0, math.pi / 2, math.pi, 0.7]) {
    test('mount direction $angle with vibration', () {
      final d = StrokeDetector();
      feed(d, angle: angle, noise: 0.2);
      expect(d.strokesPerMinute, closeTo(24, 0.5));
    });
  }
  test('tilted mount, asymmetric cycle and recovery vibration', () {
    final d = StrokeDetector();
    for (var i = 0; i < 3000; i++) {
      final t = i / 50;
      final phase = 2 * math.pi * 0.4 * t;
      final a = math.sin(phase + 0.8) + 0.25 * math.sin(2 * phase);
      // Rotate both gravity and motion by 45 degrees, preserving orthogonality.
      d.addSample((9.81 + a) / math.sqrt(2), 0, (9.81 - a) / math.sqrt(2),
          DateTime(2026).add(Duration(milliseconds: i * 20)));
    }
    expect(d.strokesPerMinute, closeTo(24, 0.5));
    expect(d.totalStrokes, closeTo(24, 3));
  });

  test('cadence changes converge and session mean weights intervals by time',
      () {
    final d = StrokeDetector();
    feed(d, spm: 20, seconds: 60);
    feed(d, spm: 30, seconds: 60, offset: 60);
    expect(d.strokesPerMinute, closeTo(30, 0.5));
    expect(d.averageStrokeRate, inInclusiveRange(24, 26));
    for (var i = 1; i < d.strokeTimes.length; i++) {
      expect(d.strokeTimes[i].difference(d.strokeTimes[i - 1]),
          greaterThanOrEqualTo(StrokeDetector.minInterval));
    }
  });

  test('still water and small vibration do not arm the detector', () {
    final d = StrokeDetector();
    for (var i = 0; i < 3000; i++) {
      d.addSample(0.1 * math.sin(i.toDouble()), 0, 9.81,
          DateTime(2026).add(Duration(milliseconds: i * 20)));
    }
    expect(d.totalStrokes, 0);
  });

  test('vertical waves alone are not strokes', () {
    final d = StrokeDetector();
    feed(d, verticalOnly: true);
    expect(d.totalStrokes, 0);
  });
  test('silence expires cadence and restart excludes pause from average', () {
    final d = StrokeDetector();
    feed(d);
    d.expire(DateTime(2026).add(const Duration(seconds: 70)));
    expect(d.strokesPerMinute, 0);
    feed(d, offset: 80);
    expect(d.averageStrokeRate, closeTo(24, 0.5));
  });
  test('invalid and out-of-order samples do not corrupt filters', () {
    final d = StrokeDetector();
    feed(d);
    final count = d.totalStrokes;
    d.addSample(double.nan, 0, 9.81, DateTime(2027));
    d.addSample(1, 0, 9.81, DateTime(2025));
    expect(d.totalStrokes, count);
    expect(d.strokesPerMinute.isFinite, isTrue);
    d.reset();
    expect(d.totalStrokes, 0);
    expect(d.averageStrokeRate, 0);
  });
}
