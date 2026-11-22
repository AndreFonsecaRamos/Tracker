import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:remo/exp_gps.dart';
import 'package:remo/heart_rate_controller.dart';
import 'package:remo/just_row.dart';
import 'package:remo/movement_analyzer.dart';
import 'package:remo/pagina_metros.dart';
import 'package:remo/segunda_pagina.dart';

class _TestGps extends GPSController {
  final permission = Completer<void>();
  int starts = 0;
  @override
  Future<void> getPermissao() => permission.future;
  @override
  void iniciarTracking(ImprovedMovementAnalyzer analyzer,
      {HeartRateController? hrController}) {
    starts++;
  }
}

Future<void> _showScreen(
    WidgetTester tester, Widget screen, _TestGps gps) async {
  tester.view.physicalSize = const Size(500, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.binding.defaultBinaryMessenger.setMockMessageHandler(
    'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
    (_) async => const StandardMessageCodec().encodeMessage(<Object?>[null]),
  );
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<GPSController>.value(value: gps),
      ChangeNotifierProvider(
          create: (_) =>
              ImprovedMovementAnalyzer(events: const Stream.empty())),
      ChangeNotifierProvider(create: (_) => HeartRateController()),
    ],
    child: MaterialApp(home: screen),
  ));
  await tester.pump();
}

void main() {
  for (final rest in [Duration.zero, const Duration(seconds: 2)]) {
    testWidgets('Timed intervals enter the next series after $rest',
        (tester) async {
      final gps = _TestGps()..permission.complete();
      await _showScreen(
          tester,
          SegundaPagina(tempo: const Duration(seconds: 1), intervalo: rest),
          gps);
      await tester.tap(find.text('Start'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      if (rest > Duration.zero) {
        expect(find.text('REST'), findsOneWidget);
        await tester.tap(find.text('Pause'));
        await tester.pump(const Duration(seconds: 3));
        expect(find.text('Série 1'), findsOneWidget);
        await tester.tap(find.text('Start'));
        await tester.pump(rest);
      }
      expect(find.text('Série 2'), findsOneWidget);
      expect(find.text('WORK'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      gps.dispose();
    });
  }
  const distance = PaginaMetros(metros: 10, intervalo: Duration(seconds: 4));
  for (final screen in const <Widget>[
    JustRow(),
    SegundaPagina(tempo: Duration(seconds: 5), intervalo: Duration(seconds: 2)),
    distance,
  ]) {
    testWidgets('${screen.runtimeType} reset cancels pending GPS start',
        (tester) async {
      final gps = _TestGps();
      await _showScreen(tester, screen, gps);
      await tester.tap(find.text('Start'));
      await tester.tap(find.text('Reset'));
      gps.permission.complete();
      await tester.pump(const Duration(seconds: 4));
      expect(gps.starts, 0);
      await tester.pumpWidget(const SizedBox());
      gps.dispose();
    });
  }

  testWidgets('Distance rest pauses, resumes and retains all series in summary',
      (tester) async {
    final gps = _TestGps()..permission.complete();
    await _showScreen(tester, distance, gps);
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    gps.distanciaTotal = gps.distanciaSessao = 10;
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('REST'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.tap(find.text('Pause'));
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Série 1'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('REST'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Série 2'), findsOneWidget);
    expect(gps.distanciaTotal, 0);
    expect(gps.distanciaSessao, 10);
    await tester.tap(find.text('Pause'));
    await tester.pump();
    await tester.tap(find.text('FINALIZAR E EXPORTAR (STRAVA)'));
    await tester.pumpAndSettle();
    expect(find.text('Distância Total: 10m'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    gps.dispose();
  });
}
