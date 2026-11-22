import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:remo/exp_gps.dart';
import 'package:remo/services/tcx_export_service.dart';
import 'package:remo/services/workout_store.dart';

void main() {
  late Directory directory;
  late WorkoutStore store;
  late GPSController gps;
  final start = DateTime.utc(2026, 11, 18);
  late DateTime now;

  void sample(int second,
      {double speed = 4,
      double speedAccuracy = 1,
      double accuracy = 3,
      double latitude = 40,
      int? receivedAt,
      int heartRate = 0,
      int cadence = 0,
      bool recording = true}) {
    now = start.add(Duration(seconds: receivedAt ?? second));
    gps.processPosition(
        Position(
            latitude: latitude,
            longitude: -8,
            timestamp: start.add(Duration(seconds: second)),
            speed: speed,
            speedAccuracy: speedAccuracy,
            accuracy: accuracy,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0),
        recording: recording,
        heartRate: heartRate,
        cadence: cadence);
  }

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('remo-gps-');
    store = WorkoutStore(directory: () async => directory);
    now = start;
    gps = GPSController(store: store, clock: () => now);
  });
  tearDown(() async {
    gps.dispose();
    await store.flush();
    await directory.delete(recursive: true);
  });

  test('Unreliable speed falls back to displacement beyond both uncertainties',
      () {
    sample(0, accuracy: 15);
    sample(1, speed: 20, speedAccuracy: -1, accuracy: 1, latitude: 40.00009);
    expect(gps.sessaoAtual.length, 2);
    expect(gps.distanciaTotal, 0);
    sample(2, speed: -1, accuracy: 1, latitude: 40.00014);
    expect(gps.distanciaTotal, closeTo(5.56, 0.1));
  });

  test('Isolated low speed while displacing affects the log before the display', () {
    sample(0);
    sample(1, latitude: 40.00004);
    sample(2, speed: 0.05, latitude: 40.00008);
    expect(gps.parcialPor500m, closeTo(125, 0.01));
    expect(gps.sessaoAtual.last.velocidade, 0.05);
    expect(gps.distanciaSessao, 4);
    sample(3, speed: 0, latitude: 40.00008);
    expect(gps.parcialPor500m, greaterThan(125));
    sample(4, speed: 0, latitude: 40.00008);
    sample(5, speed: 0, latitude: 40.00008);
    expect(gps.getParcialFormatado(), '--:--');
  });

  test('Accepted speed, jitter and rejected fixes preserve the reference', () {
    sample(0);
    sample(1, speed: 0, latitude: 40.00001);
    sample(2, accuracy: 16);
    sample(2, latitude: 41);
    sample(2, speed: 14);
    sample(1);
    sample(2);
    expect(gps.sessaoAtual.length, 3);
    expect(gps.distanciaSessao, 4);
    expect(gps.tempoAtivoSegundos, 1);
    for (var i = 3; i <= 6; i++) {
      sample(i, speed: 0);
    }
    expect(gps.emPausaAutomatica, isTrue);
    expect(gps.getParcialFormatado(), '--:--');
    expect(gps.distanciaSessao, 4);
  });

  test('Silence and stale deliveries cannot bridge a gap or restore signal',
      () {
    sample(0);
    sample(1);
    now = start.add(const Duration(seconds: 9));
    gps.checkSignal();
    expect(gps.sinalPerdido, isTrue);
    expect(gps.getParcialFormatado(), '--:--');
    sample(2, receivedAt: 9);
    expect(gps.sinalPerdido, isTrue);
    sample(5, receivedAt: 9);
    expect(gps.sinalPerdido, isFalse);
    expect(gps.distanciaSessao, 4);
    expect(
        gps.sessaoAtual.last.segmento, isNot(gps.sessaoAtual.first.segmento));
    sample(10, receivedAt: 10);
    expect(gps.distanciaSessao, 24);
  });

  test('Pause and new series preserve recoverable points and TCX tracks',
      () async {
    sample(0);
    sample(1);
    await gps.pararTracking();
    sample(2, recording: false);
    gps.resetSerie();
    sample(3);
    sample(4);
    expect(gps.distanciaTotal, 4);
    expect(gps.distanciaSessao, 8);
    await store.flush();
    final journal =
        (await Directory('${directory.path}/workouts').list().single) as File;
    await journal.writeAsString('{"time":', mode: FileMode.append);
    final reopened = WorkoutStore(directory: () async => directory);
    final points = (await reopened.list()).single.points;
    expect(
        points.map((p) => p.toJson()), gps.sessaoAtual.map((p) => p.toJson()));
    final xml = TcxExportService.buildXml(
        sessaoAtual: points, distanciaTotal: points.last.distanciaAcumulada);
    expect('<Track>'.allMatches(xml).length, 2);
    expect(xml, contains('<TotalTimeSeconds>2.000</TotalTimeSeconds>'));
    expect(xml, contains('<DistanceMeters>8.0</DistanceMeters>'));
  });

  test('TCX keeps the representable byte limits and omits oversized values',
      () {
    sample(0, heartRate: 255, cadence: 254);
    sample(1, heartRate: 256, cadence: 255);
    final xml = TcxExportService.buildXml(
        sessaoAtual: gps.sessaoAtual, distanciaTotal: gps.distanciaSessao);
    expect(xml, contains('<Value>255</Value>'));
    expect(xml, contains('<Cadence>254</Cadence>'));
    expect('<HeartRateBpm>'.allMatches(xml).length, 1);
    expect('<Cadence>'.allMatches(xml).length, 1);
    expect(gps.sessaoAtual.last.frequenciaCardiaca, 256);
  });

  test('Later successful writes cannot hide a missing point', () async {
    final obstruction = await File('${directory.path}/workouts').create();
    sample(0);
    await expectLater(store.flush(), throwsA(isA<FileSystemException>()));
    await gps.pararTracking();
    expect(gps.erro, contains('Falha ao guardar'));
    await obstruction.delete();
    sample(1);
    await expectLater(store.flush(), throwsA(isA<FileSystemException>()));
    expect((await store.list()).single.points.length, 1);
    expect(gps.erro, contains('Falha ao guardar'));
    expect(gps.sessaoAtual.length, 2);
    final repair = gps.pararTracking();
    sample(2);
    await repair;
    await store.flush();
    expect(gps.erro, isEmpty);
    await gps.pararTracking();
    expect((await store.list()).single.points.map((p) => p.toJson()),
        gps.sessaoAtual.map((p) => p.toJson()));
  });
}
