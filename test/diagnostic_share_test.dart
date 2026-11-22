import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:remo/diagnostic_controls.dart';
import 'package:remo/services/workout_diagnostic.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';
import 'package:share_plus_platform_interface/method_channel/method_channel_share.dart';

class _SavedDiagnostic extends WorkoutDiagnostic {
  final File file;
  _SavedDiagnostic(this.file);
  @override
  Future<File?> latestFile() async => file;
}

void main() {
  testWidgets('Settings hands the latest trace to the mobile share channel',
      (tester) async {
    final folder = Directory.systemTemp.createTempSync('remo_share');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/trace.jsonl')..writeAsStringSync('{}\n');
    final previous = SharePlatform.instance;
    SharePlatform.instance = MethodChannelShare();
    addTearDown(() => SharePlatform.instance = previous);
    MethodCall? shared;
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      shared = call;
      return 'shared';
    });
    final recorder = _SavedDiagnostic(file);
    await tester.pumpWidget(ChangeNotifierProvider<WorkoutDiagnostic>.value(
        value: recorder,
        child: const MaterialApp(home: Scaffold(body: DiagnosticSettings()))));
    await tester.tap(find.text('Partilhar último diagnóstico'));
    await tester.pumpAndSettle();
    expect(shared?.method, 'shareFilesWithResult');
    expect(shared?.arguments['paths'], [file.path]);
    await tester.pumpWidget(const SizedBox());
    recorder.dispose();
  });
}
