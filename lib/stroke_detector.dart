import 'dart:math' as math;

/// Numerical core. Input: accelerometer axes in m/s² and acquisition time.
/// Assumes a phone fixed to the boat; moving the mount requires recalibration.
class StrokeDetector {
  double driveThreshold = 0.30;
  static const recoveryThreshold = -0.12;
  // Project limit: 60 SPM. Six seconds also supports slow rowing at 10 SPM.
  static const minInterval = Duration(milliseconds: 1000);
  static const maxInterval = Duration(seconds: 6);
  int totalStrokes = 0;
  double strokesPerMinute = 0;
  double averageStrokeRate = 0;
  double acceleration = 0;
  DateTime? firstStrokeTime, lastStrokeTime;
  Duration? lastStrokeInterval;
  final List<DateTime> strokeTimes = [];
  final List<double> _intervals = [];
  int _validIntervals = 0;
  double _totalIntervalMs = 0;
  DateTime? _previousSample,
      _calibrationStart,
      _previousStroke,
      _pendingStrokeTime;
  List<double>? _gravity, _smooth, _axis;
  List<double> _candidateAxis = [0, 0, 0];
  double _candidateEnergy = 0;
  bool _armed = false;
  bool get calibrated => _axis != null;

  void clearSignal() {
    _previousSample =
        _calibrationStart = _previousStroke = _pendingStrokeTime = null;
    _gravity = _smooth = _axis = null;
    _candidateEnergy = 0;
    _candidateAxis = [0, 0, 0];
    _armed = false;
    acceleration = strokesPerMinute = 0;
    _intervals.clear();
  }

  void reset() {
    clearSignal();
    totalStrokes = _validIntervals = 0;
    averageStrokeRate = _totalIntervalMs = 0;
    firstStrokeTime = lastStrokeTime = null;
    lastStrokeInterval = null;
    strokeTimes.clear();
  }

  /// Returns true only for a newly accepted stroke.
  bool addSample(double x, double y, double z, DateTime time) {
    if (![x, y, z].every((v) => v.isFinite)) return false;
    final previous = _previousSample;
    if (previous != null && !time.isAfter(previous)) return false;
    // A missing half-second breaks continuity: never bridge a sensor outage.
    if (previous != null && time.difference(previous).inMilliseconds > 500) {
      clearSignal();
    }
    final raw = [x, y, z];
    if (_previousSample == null) {
      _gravity = List.of(raw);
      _smooth = List.of(raw);
      _previousSample = _calibrationStart = time;
      return false;
    }
    final dt = time.difference(_previousSample!).inMicroseconds / 1e6;
    _previousSample = time;
    // Time-based filters behave equally at 25, 50 and 100 Hz. 80 ms rejects
    // short vibrations; 3 s separates gravity/DC from the rowing cycle.
    final smoothAlpha = 1 - math.exp(-dt / 0.08);
    final gravityAlpha = 1 - math.exp(-dt / 3.0);
    for (var i = 0; i < 3; i++) {
      _smooth![i] += smoothAlpha * (raw[i] - _smooth![i]);
      _gravity![i] += gravityAlpha * (_smooth![i] - _gravity![i]);
    }
    final g2 = _dot(_gravity!, _gravity!);
    if (g2 < 1) return false;
    // Remove the component parallel to gravity, keeping the SIGN of horizontal
    // acceleration. |g+a|-|g| loses that sign and suppresses horizontal motion.
    final vertical = _dot(_smooth!, _gravity!) / g2;
    final horizontal =
        List.generate(3, (i) => _smooth![i] - vertical * _gravity![i]);
    if (_axis == null) {
      final energy = _dot(horizontal, horizontal);
      if (energy > _candidateEnergy) {
        _candidateEnergy = energy;
        _candidateAxis = List.of(horizontal);
      }
      // Observe at least two seconds before locking the mounting direction.
      // Locking prevents an axis/sign change from manufacturing extra strokes.
      if (time.difference(_calibrationStart!).inMilliseconds < 2000 ||
          _candidateEnergy < driveThreshold * driveThreshold) {
        return false;
      }
      final norm = math.sqrt(_candidateEnergy);
      _axis = _candidateAxis.map((v) => v / norm).toList();
    }
    acceleration = _dot(horizontal, _axis!);
    expire(time);
    if (acceleration < recoveryThreshold) {
      _armed = true;
      _pendingStrokeTime = null;
    }
    if (!_armed || acceleration < driveThreshold) return false;
    final strokeTime = _pendingStrokeTime ?? time;
    final interval = _previousStroke == null
        ? null
        : strokeTime.difference(_previousStroke!);
    if (_previousStroke != null &&
        time.difference(_previousStroke!) < minInterval) {
      // A crossing can fall one sample before 1000 ms at the 60 SPM boundary.
      // Hold it until the limit, without accepting any interval below it.
      if ((minInterval - time.difference(_previousStroke!)).inMicroseconds >
          dt * 1e6 * 1.5) {
        _armed = false;
      } else {
        _pendingStrokeTime = _previousStroke!.add(minInterval);
      }
      return false;
    }
    _armed = false;
    _pendingStrokeTime = null;
    _previousStroke = lastStrokeTime = strokeTime;
    firstStrokeTime ??= strokeTime;
    totalStrokes++;
    strokeTimes.add(strokeTime);
    if (strokeTimes.length > 10) strokeTimes.removeAt(0);
    lastStrokeInterval = interval;
    if (interval != null && interval <= maxInterval) {
      final ms = interval.inMicroseconds / 1000.0;
      _validIntervals++;
      _totalIntervalMs += ms;
      // Time-weighted session cadence, excluding pauses and unmeasured gaps.
      averageStrokeRate = 60000 * _validIntervals / _totalIntervalMs;
      _intervals.add(ms);
      if (_intervals.length > 5) _intervals.removeAt(0);
      final sorted = List<double>.of(_intervals)..sort();
      // Three intervals give a median that can reject one short startup cycle.
      // Keep counting strokes while the first display estimate is pending.
      if (sorted.length < 3) return true;
      final trimmed = sorted.sublist(1, sorted.length - 1);
      final mean = trimmed.reduce((a, b) => a + b) / trimmed.length;
      final spm = 60000 / mean;
      // Preserve the documented trimmed mean + EMA stability.
      strokesPerMinute =
          strokesPerMinute == 0 ? spm : 0.45 * spm + 0.55 * strokesPerMinute;
    }
    return true;
  }

  void expire(DateTime now) {
    if (_previousStroke != null &&
        now.difference(_previousStroke!) > maxInterval) {
      _previousStroke = null;
      strokesPerMinute = 0;
      _intervals.clear();
      _armed = false;
    }
  }

  static double _dot(List<double> a, List<double> b) =>
      a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
}
