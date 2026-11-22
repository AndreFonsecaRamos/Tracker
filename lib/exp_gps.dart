import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'movement_analyzer.dart';
import 'services/workout_diagnostic.dart';
import 'heart_rate_controller.dart';
import 'models/training_point.dart';
import 'services/tcx_export_service.dart';
import 'services/workout_store.dart';
export 'models/training_point.dart';

class _GpsSample {
  final DateTime time;
  final double speed, duration;
  _GpsSample(this.time, this.speed, this.duration);
}

class GPSController extends ChangeNotifier {
  GPSController({this.diagnostic, WorkoutStore? store, DateTime Function()? clock})
      : store = store ?? WorkoutStore(), _clock = clock ?? DateTime.now;
  final WorkoutDiagnostic? diagnostic;
  final WorkoutStore store;
  final DateTime Function() _clock;
  double lat = 0, long = 0;
  String _operationError = '', _storageError = '';
  String get erro => [_storageError, _operationError].where((e) => e.isNotEmpty).join('\n');
  double distanciaTotal = 0, distanciaSessao = 0, distanciaUltimaRemada = 0;
  double velocidadeAtual = 0, parcialPor500m = 0, tempoAtivoSegundos = 0;
  double _tempoAtivoSerie = 0;
  bool emPausaAutomatica = false;
  Position? ultimaPosicao;
  final List<Pontodetreino> sessaoAtual = [];
  StreamSubscription<Position>? _subscription;
  Timer? _watchdog;
  DateTime? _lastArrival, _trackingStart, _lowSpeedSince;
  final List<_GpsSample> _window = [];
  double? _ema1, _ema2;
  bool _wasRecording = false, _disposed = false;
  int _segment = 0;
  String? _sessionId;
  // Reject weak fixes; a 5 s gap must never be bridged with invented distance.
  static const _maxAccuracy = 15.0;
  static const _signalTimeout = Duration(seconds: 5);
  // Technical outlier ceiling, not a physiological claim (allows water current).
  static const _maxSpeed = 12.0;
  // Below 0.5 m/s, coordinate jitter must not accumulate distance.
  static const _movingSpeed = 0.5;

  void _notify() { if (!_disposed) notifyListeners(); }

  void iniciarTracking(ImprovedMovementAnalyzer analyzer, {HeartRateController? hrController}) {
    if (_subscription != null || _disposed) return;
    _trackingStart = _clock();
    final LocationSettings settings = Platform.isAndroid
        ? AndroidSettings(accuracy: LocationAccuracy.bestForNavigation, distanceFilter: 0,
            intervalDuration: const Duration(seconds: 1),
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: 'Treino de Remo', notificationText: 'A gravar a sessão...', enableWakeLock: true))
        : const LocationSettings(accuracy: LocationAccuracy.bestForNavigation, distanceFilter: 0);
    _subscription = Geolocator.getPositionStream(locationSettings: settings).listen(
      (p) => processPosition(p, recording: analyzer.isRecording,
          cadence: analyzer.strokesPerMinute.round(), heartRate: hrController?.heartRate ?? 0),
      onError: (Object e) {
        _operationError = 'Erro GPS: $e';
        _wasRecording = false;
        _clearSpeed();
        _notify();
      });
    _watchdog = Timer.periodic(const Duration(seconds: 1), (_) => checkSignal());
  }

  void checkSignal() {
    if (sinalPerdido) {
      if (velocidadeAtual > 0 && diagnostic?.collecting == true) {
        diagnostic!.record('gps_silence', _clock(), {'paceSecondsPer500m': 0});
      }
      _clearSpeed();
      _notify();
    }
  }

  /// Public input seam for deterministic GPS replay tests.
  void processPosition(Position p, {required bool recording, int cadence = 0, int heartRate = 0}) {
    if (_disposed) return;
    final arrival = _clock();
    void trace(String decision, {double? speed, String? source, bool held = false}) {
      if (diagnostic?.collecting != true) return;
      diagnostic!.record('gps', p.timestamp, {
        'arrivalUtc':arrival.toUtc().toIso8601String(),'lat':p.latitude,'lon':p.longitude,
        'accuracy':p.accuracy,'receiverSpeed':p.speed,'speedAccuracy':p.speedAccuracy,
        'decision':decision,'usedSpeed':speed,'source':source,'held':held,
        'paceSecondsPer500m':parcialPor500m,'recording':recording,'segment':_segment,
      });
    }
    if (!p.accuracy.isFinite || p.accuracy < 0 || p.accuracy > _maxAccuracy ||
        !p.latitude.isFinite || !p.longitude.isFinite || p.latitude.abs() > 90 || p.longitude.abs() > 180) {
      trace('invalid_position_or_accuracy');
      return;
    }
    if (arrival.difference(p.timestamp).abs() > _signalTimeout) { trace('stale'); return; }
    final previous = ultimaPosicao;
    if (previous != null && !p.timestamp.isAfter(previous.timestamp)) { trace('out_of_order'); return; }
    final dt = previous == null ? 0.0 : p.timestamp.difference(previous.timestamp).inMicroseconds / 1e6;
    final gap = dt > _signalTimeout.inSeconds || sinalPerdido;
    final distance = previous == null ? 0.0 : Geolocator.distanceBetween(
        previous.latitude, previous.longitude, p.latitude, p.longitude);
    // A rejected jump never becomes the reference. After an outage, reacquire
    // a baseline without counting the unknown path or duration.
    if (!gap && dt > 0 && distance / dt > _maxSpeed) { trace('position_jump'); return; }
    var speed = p.speed;
    var source = 'receiver';
    if (!speed.isFinite || speed < 0 || !p.speedAccuracy.isFinite || p.speedAccuracy < 0 || p.speedAccuracy > 2) {
      // Without reliable Doppler speed, require displacement beyond uncertainty.
      source = 'displacement';
      final uncertainty = math.max(p.accuracy, previous?.accuracy ?? 0);
      speed = dt > 0 && !gap && distance > math.max(1, uncertainty)
          ? distance / dt : 0;
    }
    if (speed > _maxSpeed) { trace('speed_limit', speed:speed, source:source); return; }
    if (gap || recording != _wasRecording) {
      _segment++;
      _clearSpeed();
      _lowSpeedSince = null;
    }
    final contiguous = previous != null && !gap && recording && _wasRecording;
    ultimaPosicao = p;
    lat = p.latitude; long = p.longitude;
    _lastArrival = arrival;
    _operationError = '';
    // When coordinates still show movement beyond their uncertainty, wait one
    // fix before feeding a near-zero receiver speed into the display filter.
    final holdDisplay = contiguous && _lowSpeedSince == null &&
        velocidadeAtual >= _movingSpeed && speed < _movingSpeed &&
        dt <= 1.5 && distance > math.max(previous.accuracy, p.accuracy);
    if (speed < _movingSpeed) {
      _lowSpeedSince ??= p.timestamp;
      emPausaAutomatica = p.timestamp.difference(_lowSpeedSince!) >= const Duration(seconds: 3);
    } else {
      _lowSpeedSince = null;
      emPausaAutomatica = false;
    }
    if (contiguous && speed >= _movingSpeed) {
      // Integrate accepted receiver speed; zero speed stays zero despite GPS jitter.
      final meters = speed * dt;
      distanciaTotal += meters;
      distanciaSessao += meters;
      distanciaUltimaRemada = meters;
      tempoAtivoSegundos += dt;
      _tempoAtivoSerie += dt;
    }
    _wasRecording = recording;
    if (!recording || emPausaAutomatica) {
      _clearSpeed();
    } else if (!holdDisplay) {
      _window.add(_GpsSample(p.timestamp, speed, dt > 0 && !gap ? dt : 1));
      _window.removeWhere((s) => p.timestamp.difference(s.time) >= const Duration(seconds: 2));
      final duration = _window.fold<double>(0, (sum, s) => sum + s.duration);
      final rolling = _window.fold<double>(0, (sum, s) => sum + s.speed * s.duration) / duration;
      // Same two-stage EMA response as documented, normalized for event spacing.
      final a1 = 1 - math.pow(1 - 0.55, dt > 0 && !gap ? dt : 1);
      final a2 = 1 - math.pow(1 - 0.35, dt > 0 && !gap ? dt : 1);
      _ema1 = _ema1 == null ? rolling : _ema1! + a1 * (rolling - _ema1!);
      _ema2 = _ema2 == null ? _ema1 : _ema2! + a2 * (_ema1! - _ema2!);
      velocidadeAtual = _ema2!;
      parcialPor500m = velocidadeAtual >= _movingSpeed ? 500 / velocidadeAtual : 0;
    }
    trace('accepted',speed:speed,source:source,held:holdDisplay);
    if (recording) {
      _sessionId ??= DateTime.now().microsecondsSinceEpoch.toString();
      final point = Pontodetreino(tempo: p.timestamp, lat: lat, long: long,
          velocidade: speed, cadencia: cadence, frequenciaCardiaca: heartRate,
          distanciaAcumulada: distanciaSessao, tempoAtivo: tempoAtivoSegundos, segmento: _segment);
      sessaoAtual.add(point);
      final id = _sessionId!;
      unawaited(store.append(id, point).catchError((Object e) {
        if (id != _sessionId || _disposed) return;
        _storageError = 'Falha ao guardar pontos deste treino. Exporta antes de sair. ($e)';
        _notify();
      }));
    }
    _notify();
  }

  void _clearSpeed() { _window.clear(); _ema1 = _ema2 = null; velocidadeAtual = parcialPor500m = 0; }
  bool get sinalPerdido {
    final since = _lastArrival ?? _trackingStart;
    return since != null && _clock().difference(since) > _signalTimeout;
  }
  String getParcialFormatado() => _formatPace(parcialPor500m);
  String getAverageParcialFormatado() => distanciaTotal < 10 ? '--:--' : _formatPace(500 * _tempoAtivoSerie / distanciaTotal);
  static String _formatPace(double seconds) {
    if (!seconds.isFinite || seconds <= 0 || seconds > 3600) return '--:--';
    final rounded = seconds.round();
    return '${rounded ~/ 60}:${(rounded % 60).toString().padLeft(2, '0')}';
  }
  double getVelocidadeKmh() => velocidadeAtual * 3.6;
  String getQualidadeGPS() => sinalPerdido ? 'Sinal perdido' : ultimaPosicao == null
      ? 'A procurar...' : 'Precisão: ${ultimaPosicao!.accuracy.toStringAsFixed(1)} m';

  Future<void> pararTracking() async {
    final subscription = _subscription;
    _subscription = null;
    _watchdog?.cancel(); _watchdog = null;
    ultimaPosicao = null; _wasRecording = false;
    _lastArrival = _trackingStart = _lowSpeedSince = null;
    emPausaAutomatica = false;
    _segment++; _clearSpeed();
    final save = _checkpoint();
    await subscription?.cancel();
    await save;
  }

  Future<void> _checkpoint() async {
    final id = _sessionId;
    if (id == null) return;
    try {
      await store.checkpoint(id, sessaoAtual);
      if (id == _sessionId && _storageError.isNotEmpty) {
        _storageError = '';
        _notify();
      }
    } catch (e) {
      if (id != _sessionId) return;
      _storageError = 'Falha ao guardar treino. Exporta antes de sair. ($e)';
      _notify();
    }
  }

  /// A new interval must not destroy the session journal or export history.
  void resetSerie() {
    distanciaTotal = distanciaUltimaRemada = _tempoAtivoSerie = 0;
    ultimaPosicao = null; _wasRecording = false; _segment++;
    _clearSpeed(); _lowSpeedSince = null; emPausaAutomatica = false;
    _notify();
  }
  void resetDados() {
    resetSerie();
    distanciaSessao = tempoAtivoSegundos = 0;
    sessaoAtual.clear(); _sessionId = null;
    _storageError = _operationError = ''; _notify();
  }
  Future<void> getPermissao() async {
    if (!await Geolocator.isLocationServiceEnabled()) throw Exception('Localização desligada.');
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      throw Exception('Permissão de localização negada. Verifica as definições.');
    }
  }
  Future<void> exportarTreinoTCX() async {
    final id = _sessionId;
    final points = List.of(sessaoAtual);
    final distance = distanciaSessao;
    await _checkpoint();
    final error = await TcxExportService.exportarTreinoTCX(sessaoAtual: points,
        distanciaTotal: distance);
    if (id != _sessionId || _disposed) return;
    _operationError = error ?? '';
    _notify();
  }
  @override
  void dispose() { _disposed = true; unawaited(pararTracking()); super.dispose(); }
}
