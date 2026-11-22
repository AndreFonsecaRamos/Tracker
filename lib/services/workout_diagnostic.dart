import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

Future<String> _appVersion() async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version}+${info.buildNumber}';
}

/// One local trace per opted-in workout. Sensor callbacks only enqueue rows.
class WorkoutDiagnostic extends ChangeNotifier {
  WorkoutDiagnostic(
      {this.directory = getApplicationDocumentsDirectory,
      this.version = _appVersion});
  final Future<Directory> Function() directory;
  final Future<String> Function() version;
  bool armed = false;
  String error = '';
  _Trace? _session;
  _Trace? _latest;
  Timer? _timer;
  bool _disposed = false;
  bool get active => _session != null;
  bool get collecting => active && error.isEmpty;

  void arm(bool value) {
    armed = value;
    notifyListeners();
  }

  void begin(double drive, double recovery) {
    if (!armed || active) return;
    armed = false;
    error = '';
    final now = DateTime.now().toUtc();
    final trace = _Trace(now.microsecondsSinceEpoch.toString());
    _latest = _session = trace;
    trace.pending = _initialize(trace, now, drive, recovery);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => flush());
    notifyListeners();
  }

  Future<Directory> _folder() async =>
      Directory('${(await directory()).path}/diagnostics');

  Future<void> _initialize(
      _Trace trace, DateTime now, double drive, double recovery) async {
    try {
      final folder = await _folder();
      await folder.create(recursive: true);
      final file = File('${folder.path}/diagnostico_${trace.id}.jsonl');
      final header = {
        'type': 'header',
        'schema': 1,
        'utc': now.toIso8601String(),
        'app': await version(),
        'driveThreshold': drive,
        'recoveryThreshold': recovery,
        'requestedHz': 50
      };
      await file.writeAsString('${jsonEncode(header)}\n', flush: true);
      trace.file = file;
    } catch (e) {
      _fail(trace, e);
    }
  }

  void _fail(_Trace trace, Object reason) {
    trace.failed = true;
    if (_latest != trace || _disposed) return;
    error = 'Diagnóstico interrompido: $reason';
    _timer?.cancel();
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
  }

  void record(String type, DateTime time, Map<String, Object?> values) {
    final trace = _session;
    if (trace == null || trace.failed) return;
    // About ten seconds at nominal 50 Hz. Bound backlog on a stalled disk.
    if (trace.buffer.length >= 600) {
      _fail(trace, 'escrita demasiado lenta');
      return;
    }
    trace.buffer.add(jsonEncode({
      'type': type,
      'utc': time.toUtc().toIso8601String(),
      ...values.map(
          (k, v) => MapEntry(k, v is double && !v.isFinite ? v.toString() : v))
    }));
  }

  void phase(String name, {int? series, String? mode}) {
    if (!collecting) return;
    record('phase', DateTime.now(), {
      'name': name,
      if (series != null) 'series': series,
      if (mode != null) 'mode': mode
    });
  }

  Future<void> flush() async {
    final trace = _session ?? _latest;
    if (trace != null) await _drain(trace);
  }

  Future<void> _drain(_Trace trace) async {
    await trace.pending;
    // A concurrent drain can have started while awaiting initialization.
    if (trace.writing) {
      await trace.pending;
      return _drain(trace);
    }
    if (trace.buffer.isEmpty || trace.file == null || trace.failed) return;
    final batch = '${trace.buffer.join('\n')}\n';
    trace.buffer.clear();
    trace.writing = true;
    trace.pending = _write(trace, batch);
    await trace.pending;
  }

  Future<void> _write(_Trace trace, String batch) async {
    try {
      await trace.file!
          .writeAsString(batch, mode: FileMode.append, flush: true);
    } catch (e) {
      _fail(trace, e);
    } finally {
      trace.writing = false;
    }
  }

  void finish() {
    final trace = _session;
    if (trace == null) return;
    phase('end');
    _timer?.cancel();
    _session = null;
    unawaited(_drain(trace));
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
  }

  Future<File?> latestFile() async {
    final trace = _latest;
    if (trace != null) {
      await _drain(trace);
      await trace.pending;
      return trace.file;
    }
    final folder = await _folder();
    if (!await folder.exists()) return null;
    final files = await folder
        .list()
        .where((f) => f is File && f.path.endsWith('.jsonl'))
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return files.isEmpty ? null : File(files.first.path);
  }

  @override
  void dispose() {
    _disposed = true;
    finish();
    super.dispose();
  }
}

class _Trace {
  _Trace(this.id);
  final String id;
  File? file;
  final buffer = <String>[];
  Future<void> pending = Future.value();
  bool writing = false, failed = false;
}
