import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:remo/exp_gps.dart';
import 'package:remo/movement_analyzer.dart';
import 'package:remo/services/workout_diagnostic.dart';
import 'package:remo/services/workout_store.dart';
import 'package:remo/stroke_detector.dart';

void main() {
  late Directory folder;
  late WorkoutDiagnostic recorder;
  final start = DateTime.utc(2026, 11, 22);
  setUp(() async {
    folder = await Directory.systemTemp.createTemp('remo_diag');
    recorder = WorkoutDiagnostic(
        directory: () async => folder, version: () async => 'test');
  });
  tearDown(() async {
    recorder.dispose();
    await recorder.flush();
    await folder.delete(recursive: true);
  });
  Future<List<Map<String, dynamic>>> rows() async {
    final file = await recorder.latestFile();
    return (await file!.readAsLines())
        .map((s) => jsonDecode(s) as Map<String, dynamic>)
        .toList();
  }

  test(
      'Two recording segments without GPS replay the accepted strokes and cadence',
      () async {
    final events = StreamController<AccelerometerEvent>.broadcast(sync: true);
    final analyzer =
        ImprovedMovementAnalyzer(events: events.stream, diagnostic: recorder);
    final standard = ImprovedMovementAnalyzer(events: events.stream);
    recorder.arm(true);
    for (final offset in [0, 40]) {
      analyzer.startRecording();
      standard.startRecording();
      for (var i = 0; i < 1000; i++) {
        events.add(AccelerometerEvent(math.sin(2 * math.pi * i / 150), 0, 9.81,
            start.add(Duration(milliseconds: offset * 1000 + i * 20))));
        if (i % 100 == 0) await recorder.flush();
      }
      expect(analyzer.totalStrokes, standard.totalStrokes);
      expect(analyzer.strokesPerMinute, standard.strokesPerMinute);
      analyzer.stopRecording();
      standard.stopRecording();
    }
    recorder.finish();
    final data = await rows();
    expect(data.first['app'], 'test');
    expect(data.where((r) => r['type'] == 'accel').length, 2000);
    final replay = StrokeDetector();
    for (final row in data) {
      if (row['name'] == 'recording') replay.clearSignal();
      if (row['type'] != 'accel') continue;
      final accepted = replay.addSample(
          row['x'], row['y'], row['z'], DateTime.parse(row['utc']));
      expect(accepted, row['stroke']);
      expect(replay.strokesPerMinute, row['spm']);
      if (accepted) {
        expect(
            row['strokeUtc'], replay.lastStrokeTime!.toUtc().toIso8601String());
      }
    }
    expect(replay.totalStrokes, greaterThan(6));
    expect(data.last['name'], 'end');
    final original = await recorder.latestFile();
    final reopened = WorkoutDiagnostic(directory: () async => folder);
    expect((await reopened.latestFile())?.uri, original?.uri);
    reopened.dispose();
    analyzer.startRecording();
    expect(recorder.active, false);
    analyzer.dispose();
    standard.dispose();
    await events.close();
  });
  test(
      'GPS records held pace, rejected fix and confirmed stop without changing metrics',
      () async {
    var now = start;
    final gps = GPSController(
        diagnostic: recorder,
        clock: () => now,
        store: WorkoutStore(directory: () async => folder));
    final control = GPSController(
        clock: () => now, store: WorkoutStore(directory: () async => folder));
    recorder.arm(true);
    recorder.begin(.3, -.12);
    for (var i = 0; i < 8; i++) {
      now = start.add(Duration(seconds: i));
      final pos = Position(
          latitude: 40 + .00004 * math.min(i, 2),
          longitude: -8,
          timestamp: now,
          accuracy: i == 3 ? 22 : 2,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: i < 2 ? 4 : 0,
          speedAccuracy: 1);
      for (final g in [gps, control]) {
        g.processPosition(pos, recording: true);
      }
      expect(gps.parcialPor500m, control.parcialPor500m);
      expect(gps.distanciaSessao, control.distanciaSessao);
    }
    final fixes = (await rows()).where((r) => r['type'] == 'gps').toList();
    expect(fixes.length, 8);
    expect(fixes[2]['held'], true);
    expect(fixes[2]['paceSecondsPer500m'], 125);
    expect(fixes[3]['decision'], 'invalid_position_or_accuracy');
    expect(fixes.last['paceSecondsPer500m'], 0);
    for (final g in [gps, control]) {
      await g.pararTracking();
      g.dispose();
    }
  });
  test(
      'Write failure stops capture, signals error and retains completed batches',
      () async {
    recorder.arm(true);
    recorder.begin(.3, -.12);
    recorder.phase('work');
    final file = (await recorder.latestFile())!;
    final saved = await file.readAsString();
    final backup = await file.rename('${file.path}.bak');
    await Directory(file.path).create();
    recorder.phase('rest');
    await recorder.flush();
    expect(recorder.error, isNotEmpty);
    expect(recorder.collecting, false);
    await Directory(file.path).delete();
    await backup.rename(file.path);
    recorder.finish();
    expect(await (await recorder.latestFile())!.readAsString(), saved);
  });
}
