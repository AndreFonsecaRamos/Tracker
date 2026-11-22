import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/training_point.dart';

class SavedWorkout {
  final String id;
  final List<Pontodetreino> points;
  const SavedWorkout(this.id, this.points);
}

/// Append-only journal: each accepted GPS point is flushed separately. A crash
/// can truncate the last line, without invalidating previously saved points.
class WorkoutStore {
  WorkoutStore({Future<Directory> Function()? directory})
      : _directory = directory ?? getApplicationDocumentsDirectory;
  final Future<Directory> Function() _directory;
  Future<void> _pending = Future.value();
  final _failures = <String, Object>{};

  Future<Directory> _folder() async =>
      Directory('${(await _directory()).path}/workouts').create(recursive: true);

  Future<void> _enqueue(String id, Future<void> Function() write) {
    if (!RegExp(r'^\d+$').hasMatch(id)) throw ArgumentError('Invalid session id');
    final result = _pending.then((_) async {
      try {
        await write();
      } catch (error) {
        _failures[id] = error;
        rethrow;
      }
    });
    _pending = result.catchError((Object _) {});
    return result;
  }

  Future<void> append(String id, Pontodetreino point) {
    return _enqueue(id, () async {
      final folder = await _folder();
      final file = File('${folder.path}/$id.jsonl');
      final line = '${jsonEncode(point.toJson())}\n';
      await file.writeAsString(line, mode: FileMode.append, flush: true);
    });
  }

  /// Queue the snapshot before any later points. Replacing the journal also
  /// repairs a partially written line without appending duplicate points.
  Future<void> checkpoint(String id, List<Pontodetreino> points) {
    final snapshot = List.of(points);
    return _enqueue(id, () async {
      if (!_failures.containsKey(id)) return;
      final folder = await _folder();
      final temp = File('${folder.path}/$id.repair');
      final output = await temp.open(mode: FileMode.write);
      try {
        for (final point in snapshot) {
          await output.writeString('${jsonEncode(point.toJson())}\n');
        }
        await output.flush();
      } finally {
        await output.close();
      }
      await temp.rename('${folder.path}/$id.jsonl');
      _failures.remove(id);
    });
  }

  Future<void> flush() async {
    await _pending;
    if (_failures.isNotEmpty) throw _failures.values.first;
  }

  Future<List<SavedWorkout>> list() async {
    // Even after a write failure, intact journal entries remain readable.
    await _pending;
    final result = <SavedWorkout>[];
    await for (final entry in (await _folder()).list()) {
      if (entry is! File || !entry.path.endsWith('.jsonl')) continue;
      final points = <Pontodetreino>[];
      for (final line in await entry.readAsLines()) {
        try {
          final json = jsonDecode(line) as Map<String, dynamic>;
          points.add(Pontodetreino.fromJson(json));
        } on FormatException { continue; }
        on TypeError { continue; }
      }
      if (points.isNotEmpty) result.add(SavedWorkout(entry.uri.pathSegments.last, points));
    }
    result.sort((a, b) => b.points.first.tempo.compareTo(a.points.first.tempo));
    return result;
  }
}
