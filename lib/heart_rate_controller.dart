import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class HeartRateController extends ChangeNotifier {
  HeartRateController({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  final DateTime Function() _clock;
  // Tolerate a few missed notifications, then stop exporting an old sample.
  static const measurementTimeout = Duration(seconds: 5);
  DateTime? _lastMeasurement;
  Timer? _measurementTimer;
  int _bpm = 0;
  int get heartRate {
    final measured = _lastMeasurement;
    if (measured == null) return 0;
    final age = _clock().difference(measured);
    return age.isNegative || age >= measurementTimeout ? 0 : _bpm;
  }
  bool isScanning = false, isConnected = false, isConnecting = false;
  String connectedDeviceName = '', errorMessage = '';
  List<ScanResult> scanResults = [];
  BluetoothDevice? _device;
  StreamSubscription<List<ScanResult>>? _scanSubscription;
  StreamSubscription<List<int>>? _hrSubscription;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;
  Timer? _scanTimer, _retryTimer;
  int _generation = 0, _scanGeneration = 0, _attempts = 0;
  bool _disposed = false;
  static const hrServiceUuid = '180d', hrMeasurementUuid = '2a37';
  void _notify() { if (!_disposed) notifyListeners(); }
  bool _current(int token) => !_disposed && token == _generation;

  Future<void> startScan() async {
    if (isScanning || _disposed) return;
    final token = ++_scanGeneration;
    isScanning = true; errorMessage = ''; scanResults = []; _notify();
    try {
      if (!await FlutterBluePlus.isSupported) throw StateError('Bluetooth indisponível');
      if (_disposed || token != _scanGeneration) return;
      await _scanSubscription?.cancel();
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        if (!_disposed && token == _scanGeneration) { scanResults = results; _notify(); }
      });
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10), withServices: [Guid(hrServiceUuid)]);
      if (_disposed || token != _scanGeneration) { await FlutterBluePlus.stopScan(); return; }
      _scanTimer = Timer(const Duration(seconds: 10), stopScan);
    } catch (e) {
      if (!_disposed && token == _scanGeneration) {
        isScanning = false; errorMessage = 'Erro Bluetooth: $e'; _notify();
      }
    }
  }
  Future<void> stopScan() async {
    ++_scanGeneration;
    _scanTimer?.cancel(); _scanTimer = null;
    final subscription = _scanSubscription; _scanSubscription = null;
    isScanning = false; _notify();
    await subscription?.cancel();
    try { await FlutterBluePlus.stopScan(); } catch (_) {}
  }
  Future<void> connectToDevice(BluetoothDevice device) async {
    if (_disposed || isConnecting) return;
    final cleanup = disconnect();
    final token = _generation;
    isConnecting = true;
    _notify();
    await cleanup;
    if (!_current(token)) return;
    _device = device; _attempts = 0;
    connectedDeviceName = device.platformName.isEmpty ? 'Banda cardíaca' : device.platformName;
    await _connect(device, token);
  }
  Future<void> _connect(BluetoothDevice device, int token) async {
    if (!_current(token)) return;
    isConnecting = true; errorMessage = ''; _notify();
    try {
      await _hrSubscription?.cancel(); _hrSubscription = null;
      await _connectionSubscription?.cancel(); _connectionSubscription = null;
      if (!_current(token)) return;
      await device.connect(timeout: const Duration(seconds: 10));
      if (!_current(token)) return;
      final services = await device.discoverServices();
      if (!_current(token)) return;
      BluetoothCharacteristic? measurement;
      for (final service in services) {
        if (service.uuid != Guid(hrServiceUuid)) continue;
        for (final characteristic in service.characteristics) {
          if (characteristic.uuid == Guid(hrMeasurementUuid)) measurement = characteristic;
        }
      }
      if (measurement == null) throw StateError('Banda sem medição cardíaca compatível');
      _hrSubscription = measurement.onValueReceived.listen((data) {
        if (!_current(token)) return;
        acceptMeasurement(data);
      });
      await measurement.setNotifyValue(true);
      if (!_current(token)) return;
      isConnected = true; isConnecting = false; _attempts = 0;
      _connectionSubscription = device.connectionState.listen((state) {
        if (_current(token) && state == BluetoothConnectionState.disconnected) {
          isConnected = false; _clearMeasurement(); _scheduleRetry(device, token);
        }
      });
      _notify();
    } catch (e) {
      if (!_current(token)) return;
      isConnected = isConnecting = false; _clearMeasurement();
      errorMessage = 'Ligação Bluetooth: $e';
      _scheduleRetry(device, token);
    }
  }
  void _scheduleRetry(BluetoothDevice device, int token) {
    if (!_current(token) || _retryTimer != null) return;
    if (_attempts >= 3) {
      isConnecting = false;
      errorMessage = 'Ligação perdida. Volta a ligar a banda.';
      _notify(); return;
    }
    // Bounded exponential backoff: 2, 4, 8 seconds. Rediscover and resubscribe
    // on every connection: old notification handles do not survive disconnect.
    final delay = Duration(seconds: 2 << _attempts++);
    isConnecting = true; _notify();
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (_current(token)) unawaited(_connect(device, token));
    });
  }
  static int? parseHeartRate(List<int> data) {
    if (data.length < 2) return null;
    final wide = data[0] & 1 != 0;
    if (wide && data.length < 3) return null;
    final value = wide ? data[1] | (data[2] << 8) : data[1];
    return value > 0 ? value : null;
  }
  void acceptMeasurement(List<int> data) {
    if (_disposed) return;
    final value = parseHeartRate(data);
    if (value == null) return;
    _bpm = value;
    _lastMeasurement = _clock();
    _measurementTimer?.cancel();
    _measurementTimer = Timer(measurementTimeout, reset);
    _notify();
  }
  void _clearMeasurement() {
    _measurementTimer?.cancel();
    _measurementTimer = null;
    _lastMeasurement = null;
    _bpm = 0;
  }
  Future<void> disconnect() async {
    ++_generation;
    _retryTimer?.cancel(); _retryTimer = null;
    final device = _device; _device = null;
    final hr = _hrSubscription; _hrSubscription = null;
    final connection = _connectionSubscription; _connectionSubscription = null;
    isConnected = isConnecting = false; _clearMeasurement(); connectedDeviceName = '';
    errorMessage = ''; _notify();
    await stopScan();
    await hr?.cancel(); await connection?.cancel();
    try { await device?.disconnect(); } catch (_) {}
  }
  void reset() { _clearMeasurement(); _notify(); }
  @override
  void dispose() { _disposed = true; unawaited(disconnect()); super.dispose(); }
}
