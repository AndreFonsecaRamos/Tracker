import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'stroke_detector.dart';
import 'services/workout_diagnostic.dart';

class ImprovedMovementAnalyzer extends ChangeNotifier {
  ImprovedMovementAnalyzer({Stream<AccelerometerEvent>? events, this.diagnostic})
      : _events = events;
  final Stream<AccelerometerEvent>? _events;
  final WorkoutDiagnostic? diagnostic;
  final StrokeDetector _detector = StrokeDetector();
  final List<String> logPicos = [];
  double x = 0, y = 0, z = 0;
  bool isWorking = false;
  bool isRecording = false;
  String errorMessage = '';
  int get totalStrokes => _detector.totalStrokes;
  double get strokesPerMinute => _detector.strokesPerMinute;
  double get averageStrokeRate => _detector.averageStrokeRate;
  double get magnitude => _detector.acceleration;
  double get driveThreshold => _detector.driveThreshold;
  static const thresholdRecovery = StrokeDetector.recoveryThreshold;
  DateTime? get firstStrokeTime => _detector.firstStrokeTime;
  DateTime? get lastStrokeTime => _detector.lastStrokeTime;
  Duration? get lastStrokeInterval => _detector.lastStrokeInterval;
  List<DateTime> get strokeTimes => List.unmodifiable(_detector.strokeTimes);
  StreamSubscription<AccelerometerEvent>? _subscription;
  Timer? _sensorCheckTimer;
  final Stopwatch _arrivalClock = Stopwatch();
  Duration? _lastArrival;
  DateTime? _lastEventTime;
  Duration _lastNotification = Duration.zero;

  void startAnalysis() {
    if (_subscription != null) return;
    _arrivalClock.start();
    _lastArrival = null;
    _lastEventTime = null;
    _subscription = (_events ??
            accelerometerEventStream(
              samplingPeriod: const Duration(
                  milliseconds: 20), // 50 Hz for rowing + vibration filtering.
            ))
        .listen(_processAccelerometerData, onError: (Object error) {
      errorMessage = 'Erro no acelerómetro: $error';
      diagnostic?.phase('accelerometer_error');
      isWorking = false;
      _detector.clearSignal();
      notifyListeners();
    });
    _sensorCheckTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final elapsed = _arrivalClock.elapsed;
      final silence = elapsed - (_lastArrival ?? Duration.zero);
      if (silence > const Duration(seconds: 3)) {
        isWorking = false;
        errorMessage = 'Acelerómetro sem dados.';
      }
      if (_lastEventTime != null) {
        _detector.expire(_lastEventTime!.add(silence));
      }
      notifyListeners();
    });
  }

  void startRecording() {
    if (isRecording) return;
    _detector.clearSignal();
    diagnostic?.begin(driveThreshold, thresholdRecovery);
    diagnostic?.phase('recording');
    isRecording = true;
    startAnalysis();
    notifyListeners();
  }

  void stopRecording() {
    if (isRecording) {
      diagnostic?.phase('recording_stopped');
      if (diagnostic?.active == true) unawaited(diagnostic!.flush());
    }
    isRecording = false;
    _detector.clearSignal();
    stopAnalysis();
    notifyListeners();
  }

  void _processAccelerometerData(AccelerometerEvent event) {
    if (![event.x, event.y, event.z].every((v) => v.isFinite)) return;
    isWorking = true;
    errorMessage = '';
    x = event.x;
    y = event.y;
    z = event.z;
    _lastArrival = _arrivalClock.elapsed;
    _lastEventTime = event.timestamp;
    final stroke = isRecording && _detector.addSample(x, y, z, event.timestamp);
    if (isRecording && diagnostic?.collecting == true) {
      diagnostic!.record('accel', event.timestamp, {
        'x':x,'y':y,'z':z,'projected':magnitude,'calibrated':_detector.calibrated,
        'driveThreshold':driveThreshold,'stroke':stroke,
        if (stroke) 'strokeUtc':lastStrokeTime!.toUtc().toIso8601String(),
        'spm':strokesPerMinute,
      });
    }
    if (stroke) {
      logPicos
          .add('Remada #$totalStrokes (${magnitude.toStringAsFixed(2)} m/s²)');
      if (logPicos.length > 300) logPicos.removeAt(0);
    }
    // The diagnostic display needs live updates, but not 50 rebuilds/second.
    if (stroke ||
        _arrivalClock.elapsed - _lastNotification >=
            const Duration(milliseconds: 100)) {
      _lastNotification = _arrivalClock.elapsed;
      notifyListeners();
    }
  }

  String getMovementStatus() {
    if (!isWorking) return 'A aguardar sensor...';
    if (!isRecording) return 'Em pausa';
    if (!_detector.calibrated) return 'A calibrar direção...';
    if (strokesPerMinute == 0) return 'A aguardar remadas';
    return magnitude > driveThreshold ? 'Aceleração' : 'Recuperação';
  }

  void reset() {
    diagnostic?.finish();
    stopAnalysis();
    isRecording = false;
    _detector.reset();
    logPicos.clear();
    errorMessage = '';
    notifyListeners();
  }

  void stopAnalysis() {
    _sensorCheckTimer?.cancel();
    _sensorCheckTimer = null;
    _subscription?.cancel();
    _subscription = null;
    _arrivalClock.reset();
    _arrivalClock.stop();
    _lastNotification = Duration.zero;
    isWorking = false;
  }

  void updateThreshold(double value) {
    if (!value.isFinite || value < 0.05 || value > 0.8) return;
    _detector.driveThreshold = value;
    notifyListeners();
  }

  @override
  void dispose() {
    stopAnalysis();
    super.dispose();
  }
}
