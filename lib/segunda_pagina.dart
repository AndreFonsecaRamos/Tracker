import 'dart:async';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'exp_gps.dart';
import 'movement_analyzer.dart';
import 'heart_rate_controller.dart';
import 'custom_widgets.dart';
import 'diagnostic_controls.dart';

class SegundaPagina extends StatefulWidget {
  final Duration tempo;
  final Duration intervalo;

  const SegundaPagina({
    super.key,
    required this.tempo,
    required this.intervalo,
  });

  @override
  State<SegundaPagina> createState() => _SegundaPaginaState();
}

class _SegundaPaginaState extends State<SegundaPagina> with WidgetsBindingObserver {
  int comeco = 3;
  Timer? _timer;
  late GPSController _gps;
  late ImprovedMovementAnalyzer _analyzer;
  bool _starting = false;
  int _startRequest = 0;

  bool _isDescanso = false;
  Duration _tempoAtual = Duration.zero;

  late Duration _workDuration;
  late Duration _restDuration;
  Duration _tempoRestanteFase = Duration.zero;
  DateTime? _horaUltimoResume;

  int _serieAtual = 1;

  @override
  void initState() {
    super.initState();
    _gps = context.read<GPSController>();
    _analyzer = context.read<ImprovedMovementAnalyzer>();
    _workDuration = widget.tempo;
    _restDuration = widget.intervalo;
    _tempoRestanteFase = _workDuration;
    _tempoAtual = _workDuration;

    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<GPSController>().resetDados();
        context.read<ImprovedMovementAnalyzer>().reset();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      if (_horaUltimoResume != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('App em segundo plano: a recolha de sensores pode ser interrompida')),
        );
      }
    }
  }

  void _resetCounters() {
    _stopTimer();
    context.read<GPSController>().resetDados();
    context.read<ImprovedMovementAnalyzer>().reset();

    setState(() {
      _isDescanso = false;
      comeco = 3;
      _tempoRestanteFase = _workDuration;
      _tempoAtual = _workDuration;
      _horaUltimoResume = null;
      _serieAtual = 1;
    });
  }

  void _editDuration(String title, Duration initial, ValueChanged<Duration> onSaved, {bool allowZero = false}) {
    if (_timer != null && _timer!.isActive) return;
    final minController = TextEditingController(text: initial.inMinutes.toString());
    final secController = TextEditingController(text: (initial.inSeconds % 60).toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF071E27),
        title: Text(title, style: const TextStyle(color: Color(0xFFF4F8F7))),
        content: Row(
          children: [
            Expanded(
              child: TextField(
                controller: minController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Color(0xFFF4F8F7)),
                decoration: const InputDecoration(
                  labelText: "Minutos",
                  labelStyle: TextStyle(color: Color(0xFF9CB4BA)),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF24434D))),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextField(
                controller: secController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Color(0xFFF4F8F7)),
                decoration: const InputDecoration(
                  labelText: "Segundos",
                  labelStyle: TextStyle(color: Color(0xFF9CB4BA)),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF24434D))),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar", style: TextStyle(color: Color(0xFF9CB4BA))),
          ),
          TextButton(
            onPressed: () {
              final m = int.tryParse(minController.text);
              final s = int.tryParse(secController.text);
              if (m == null || s == null || m < 0 || s < 0) return;
              final duration = Duration(minutes: m, seconds: s);
              if (duration.isNegative || (!allowZero && duration == Duration.zero)) return;
              onSaved(duration);
              Navigator.pop(context);
            },
            child: const Text("Guardar", style: TextStyle(color: Color(0xFFD4EF78))),
          ),
        ],
      ),
    );
  }

  // --- GATILHO AUTOMÁTICO: TEMPO ---
  void _startTimer() {
    if (_timer != null && _timer!.isActive) return;

    _horaUltimoResume = clock.now();
    if (!_isDescanso) context.read<ImprovedMovementAnalyzer>().startRecording();
    _analyzer.diagnostic?.phase(_isDescanso ? 'rest' : 'work', series:_serieAtual, mode:'time');

    _timer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final agora = clock.now();
      final tempoPassado = agora.difference(_horaUltimoResume!);
      final tempoAmostrar = _tempoRestanteFase - tempoPassado;

      if (tempoAmostrar <= Duration.zero) {
        if (!_isDescanso && _restDuration > Duration.zero) {
          // Terminou o Trabalho, vai para Descanso
          setState(() {
            _isDescanso = true;
            _tempoRestanteFase = _restDuration;
            _tempoAtual = _restDuration;
            _horaUltimoResume = agora;
          });
          context.read<ImprovedMovementAnalyzer>().stopRecording();
          _analyzer.diagnostic?.phase('rest',series:_serieAtual);
          _gps.pararTracking();
        } else {
          // Terminou o Descanso, vai para nova Série
          setState(() {
            _isDescanso = false;
            _serieAtual++;
            _tempoRestanteFase = _workDuration;
            _tempoAtual = _workDuration;
            _horaUltimoResume = agora;
          });
          context.read<ImprovedMovementAnalyzer>().startRecording();
          _analyzer.diagnostic?.phase('work',series:_serieAtual);
          _gps.iniciarTracking(_analyzer, hrController: context.read<HeartRateController>());
        }
      } else {
        setState(() {
          _tempoAtual = tempoAmostrar;
        });
      }
    });
  }

  void _startWork() async {
    if (_starting) return;
    if (_timer != null && _timer!.isActive) {
      _stopTimer();
      return;
    }

    if (_isDescanso) {
      _startTimer();
      setState(() {});
      return;
    }
    final analyzer = context.read<ImprovedMovementAnalyzer>();
    final gps = context.read<GPSController>();
    final hr = context.read<HeartRateController>();

    _starting = true;
    final request = ++_startRequest;
    try {
      await gps.getPermissao();
      if (!mounted || request != _startRequest) return;
      gps.iniciarTracking(analyzer, hrController: hr);

      if (comeco > 0) {
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted) {
            timer.cancel();
            return;
          }

          if (comeco > 1) {
            setState(() { comeco--; });
          } else {
            timer.cancel();
            setState(() { comeco = 0; });
            gps.resetDados();
            _startTimer();
          }
        });
      } else {
        _startTimer();
      }
    } catch (e) {
      if (!mounted || request != _startRequest) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro GPS: $e')));
    } finally {
      if (request == _startRequest) _starting = false;
    }
  }

  void _stopTimer() {
    _analyzer.diagnostic?.phase('timer_stopped');
    ++_startRequest;
    _starting = false;
    setState(() {
      if (_horaUltimoResume != null) {
        _tempoRestanteFase = _tempoRestanteFase - clock.now().difference(_horaUltimoResume!);
        if (_tempoRestanteFase.isNegative) _tempoRestanteFase = Duration.zero;
        _tempoAtual = _tempoRestanteFase;
        _horaUltimoResume = null;
      }
      _timer?.cancel();
      _timer = null;
    });

    context.read<ImprovedMovementAnalyzer>().stopRecording();
    context.read<GPSController>().pararTracking();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _gps.pararTracking();
    _analyzer.stopRecording();
    _analyzer.diagnostic?.finish();
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    super.dispose();
  }

  // --- JANELA DE FIM E EXPORTAÇÃO ---
  void _showCompletionDialog() {
    final analyzer = context.read<ImprovedMovementAnalyzer>();
    final gps = context.read<GPSController>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF071E27),
          title: const Text('🏁 Treino Concluído!', style: TextStyle(color: Color(0xFFF4F8F7))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Distância Total: ${gps.distanciaTotal.toStringAsFixed(0)}m', style: const TextStyle(color: Color(0xFF9CB4BA))),
              Text('Remadas: ${analyzer.totalStrokes}', style: const TextStyle(color: Color(0xFF9CB4BA))),
              Text('Voga Média: ${analyzer.averageStrokeRate.toStringAsFixed(1)} spm', style: const TextStyle(color: Color(0xFF9CB4BA))),
            ],
          ),
          actions: [
            const DiagnosticShareButton(),
            TextButton(
              onPressed: () async {
                final nav = Navigator.of(context);
                final gps = context.read<GPSController>();
                nav.pop();

                await gps.exportarTreinoTCX();

                if (gps.erro.isNotEmpty && mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(gps.erro),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Exportar (Strava)', style: TextStyle(color: Color(0xFFD4EF78))),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _resetCounters();
              },
              child: const Text('Novo Treino', style: TextStyle(color: Color(0xFFF4F8F7))),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final minutos = _tempoAtual.inMinutes;
    final segundos = _tempoAtual.inSeconds % 60;
    final stringTempo = comeco > 0
        ? comeco.toString()
        : "${minutos.toString().padLeft(2, '0')}:${segundos.toString().padLeft(2, '0')}";

    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    if (isLandscape) {
      return Scaffold(
        appBar: diagnosticIndicator(context),
        backgroundColor: const Color(0xFFE0E0E0),
        body: Consumer3<GPSController, ImprovedMovementAnalyzer, HeartRateController>(
          builder: (context, gps, analyzer, hr, child) {
            return PM5Monitor(
          onToggle: _startWork,
          onBack: () => Navigator.pop(context),
          onExport: () async { _stopTimer(); await _gps.exportarTreinoTCX(); },
          isRunning: _timer?.isActive ?? false,
              tempo: stringTempo,
              spm: analyzer.strokesPerMinute > 0 ? analyzer.strokesPerMinute.toStringAsFixed(0) : "0",
              parcial: gps.getParcialFormatado(),
              distancia: gps.distanciaTotal.toStringAsFixed(0),
              serieAtual: _serieAtual,
              averageParcial: gps.getAverageParcialFormatado(),
              heartRate: hr.heartRate,
            );
          },
        ),
      );
    }

    final isRunning = _timer != null && _timer!.isActive;

    return Scaffold(
        appBar: diagnosticIndicator(context),
      backgroundColor: const Color(0xFF071E27),
      bottomNavigationBar: const SafeArea(top: false, child: Padding(
        padding: EdgeInsets.all(8), child: DefaultTextStyle(
          style: TextStyle(color: Colors.white), child: TrainingStatus()))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Row(
                      children: const [
                        Icon(Icons.arrow_back, color: Color(0xFFF4F8F7), size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Back',
                          style: TextStyle(color: Color(0xFFF4F8F7), fontSize: 14, fontFamily: 'Inter'),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    'VOGA',
                    style: TextStyle(
                      color: Color(0xFFF4F8F7),
                      fontSize: 17,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Time intervals',
                style: TextStyle(
                  color: Color(0xFFF4F8F7),
                  fontSize: 26,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w400,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Set your work and rest times (Tap cards to edit).',
                style: TextStyle(
                  color: Color(0xFF9CB4BA),
                  fontSize: 13,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(height: 14),
              // Work & Rest duration summary cards (Clickable)
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _editDuration("Editar Duração de Trabalho", _workDuration, (newDur) {
                        setState(() {
                          _workDuration = newDur;
                          if (!_isDescanso && (_timer == null || !_timer!.isActive)) {
                            _tempoRestanteFase = _workDuration;
                            _tempoAtual = _workDuration;
                          }
                        });
                      }),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: ShapeDecoration(
                          color: const Color(0xFF102E38),
                          shape: RoundedRectangleBorder(
                            side: const BorderSide(width: 1, color: Color(0xFF24434D)),
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: const [
                                Text('Work duration', style: TextStyle(color: Color(0xFF9CB4BA), fontSize: 11)),
                                Icon(Icons.edit, color: Color(0xFFD4EF78), size: 14),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${_workDuration.inMinutes.toString().padLeft(2, '0')}:${(_workDuration.inSeconds % 60).toString().padLeft(2, '0')}",
                              style: const TextStyle(color: Color(0xFFF4F8F7), fontSize: 18, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _editDuration("Editar Duração de Descanso", _restDuration, (newDur) {
                        setState(() {
                          _restDuration = newDur;
                          if (_isDescanso && (_timer == null || !_timer!.isActive)) {
                            _tempoRestanteFase = _restDuration;
                            _tempoAtual = _restDuration;
                          }
                        });
                      }, allowZero: true),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: ShapeDecoration(
                          color: const Color(0xFF102E38),
                          shape: RoundedRectangleBorder(
                            side: const BorderSide(width: 1, color: Color(0xFF24434D)),
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: const [
                                Text('Rest duration', style: TextStyle(color: Color(0xFF9CB4BA), fontSize: 11)),
                                Icon(Icons.edit, color: Color(0xFFD4EF78), size: 14),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${_restDuration.inMinutes.toString().padLeft(2, '0')}:${(_restDuration.inSeconds % 60).toString().padLeft(2, '0')}",
                              style: const TextStyle(color: Color(0xFFF4F8F7), fontSize: 18, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Circular Display (Expanded to fit without scrolling)
              Expanded(
                child: Center(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: ShapeDecoration(
                      color: const Color(0xFF102E38),
                      shape: const OvalBorder(
                        side: BorderSide(width: 3, color: Color(0xFF24434D)),
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isDescanso ? "REST" : "WORK",
                            style: TextStyle(
                              color: _isDescanso ? Colors.orangeAccent : const Color(0xFFD4EF78),
                              fontSize: 13,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            stringTempo,
                            style: const TextStyle(
                              color: Color(0xFFF4F8F7),
                              fontSize: 42,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              letterSpacing: -2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Série $_serieAtual",
                            style: const TextStyle(
                              color: Color(0xFF9CB4BA),
                              fontSize: 13,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _startWork,
                      child: Container(
                        height: 56,
                        decoration: ShapeDecoration(
                          color: const Color(0xFFD4EF78),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(isRunning ? Icons.pause : Icons.play_arrow, color: const Color(0xFF132C29)),
                            const SizedBox(width: 8),
                            Text(
                              isRunning ? 'Pause' : 'Start',
                              style: const TextStyle(
                                color: Color(0xFF132C29),
                                fontSize: 16,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: _resetCounters,
                    child: Container(
                      width: 96,
                      height: 56,
                      decoration: ShapeDecoration(
                        color: const Color(0xFF102E38),
                        shape: RoundedRectangleBorder(
                          side: const BorderSide(width: 1, color: Color(0xFF24434D)),
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.refresh, color: Color(0xFFC4D5D8), size: 18),
                          SizedBox(width: 6),
                          Text(
                            'Reset',
                            style: TextStyle(
                              color: Color(0xFFC4D5D8),
                              fontSize: 13,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (comeco == 0 && _timer == null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _showCompletionDialog,
                    icon: const Icon(Icons.save),
                    label: const Text("FINALIZAR E EXPORTAR (STRAVA)"),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Tap Start to begin. Tap again to pause.',
                  style: TextStyle(color: Color(0xFF9CB4BA), fontSize: 11, fontFamily: 'Inter'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
