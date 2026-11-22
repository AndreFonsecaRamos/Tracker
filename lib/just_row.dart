import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'exp_gps.dart';
import 'movement_analyzer.dart';
import 'heart_rate_controller.dart';
import 'custom_widgets.dart';
import 'diagnostic_controls.dart';

class JustRow extends StatefulWidget {
  const JustRow({super.key});

  @override
  State<JustRow> createState() => _JustRowState();
}

class _JustRowState extends State<JustRow> with WidgetsBindingObserver {
  int comeco = 3;
  Timer? _timer;
  late GPSController _gps;
  late ImprovedMovementAnalyzer _analyzer;
  bool _starting = false;
  int _startRequest = 0;

  DateTime? _horaQueComecou;
  Duration _tempoAcumuladoAntesDaPausa = Duration.zero;
  Duration _tempoAtual = Duration.zero;

  @override
  void initState() {
    super.initState();
    _gps = context.read<GPSController>();
    _analyzer = context.read<ImprovedMovementAnalyzer>();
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
      if (_horaQueComecou != null && mounted) {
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
      _horaQueComecou = null;
      _tempoAcumuladoAntesDaPausa = Duration.zero;
      _tempoAtual = Duration.zero;
      comeco = 3;
    });
  }

  void _startTimer() {
    if (_timer != null && _timer!.isActive) return;

    _horaQueComecou = DateTime.now();
    context.read<ImprovedMovementAnalyzer>().startRecording();
    _analyzer.diagnostic?.phase('work', mode:'free');

    _timer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _tempoAtual = _tempoAcumuladoAntesDaPausa + DateTime.now().difference(_horaQueComecou!);
      });
    });
  }

  void _startWork() async {
    if (_starting) return;
    if (_timer != null && _timer!.isActive) {
      _stopTimer();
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
      if (_horaQueComecou != null) {
        _tempoAcumuladoAntesDaPausa += DateTime.now().difference(_horaQueComecou!);
        _tempoAtual = _tempoAcumuladoAntesDaPausa;
        _horaQueComecou = null;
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

  @override
  Widget build(BuildContext context) {
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    final minutos = _tempoAtual.inMinutes;
    final segundos = _tempoAtual.inSeconds % 60;
    final stringTempo = comeco > 0
        ? comeco.toString()
        : "${minutos.toString().padLeft(2, '0')}:${segundos.toString().padLeft(2, '0')}";

    if (isLandscape) {
      return Scaffold(
        appBar: diagnosticIndicator(context),
        backgroundColor: const Color(0xFFE0E0E0),
        body: PM5Monitor(
          onToggle: _startWork,
          onBack: () => Navigator.pop(context),
          onExport: () async { _stopTimer(); await _gps.exportarTreinoTCX(); },
          isRunning: _timer?.isActive ?? false,
          tempo: stringTempo,
          spm: context.select<ImprovedMovementAnalyzer, String>((a) => a.strokesPerMinute > 0 ? a.strokesPerMinute.toStringAsFixed(0) : "0"),
          parcial: context.select<GPSController, String>((g) => g.getParcialFormatado()),
          distancia: context.select<GPSController, String>((g) => g.distanciaTotal.toStringAsFixed(0)),
          averageParcial: context.select<GPSController, String>((g) => g.getAverageParcialFormatado()),
          heartRate: context.select<HeartRateController, int>((hr) => hr.heartRate),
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
              const SizedBox(height: 12),
              const Text(
                'Just row',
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
                'No limits. Find your rhythm.',
                style: TextStyle(
                  color: Color(0xFF9CB4BA),
                  fontSize: 13,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(height: 16),
              // Circular Display (Expanded to fit without scrolling)
              Expanded(
                child: Center(
                  child: Container(
                    width: 250,
                    height: 250,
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
                            stringTempo,
                            style: const TextStyle(
                              color: Color(0xFFF4F8F7),
                              fontSize: 44,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              letterSpacing: -2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isRunning ? "Active" : (_tempoAtual.inSeconds > 0 ? "Paused" : "Ready"),
                            style: const TextStyle(
                              color: Color(0xFFD4EF78),
                              fontSize: 20,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Selector<GPSController, String>(
                                selector: (_, gps) => "${gps.distanciaTotal.toStringAsFixed(0)}m",
                                builder: (_, dist, __) => Text("Dist: $dist", style: const TextStyle(color: Color(0xFF9CB4BA), fontSize: 11)),
                              ),
                              const SizedBox(width: 10),
                              Selector<ImprovedMovementAnalyzer, String>(
                                selector: (_, a) => "${a.strokesPerMinute.toStringAsFixed(0)} SPM",
                                builder: (_, spm, __) => Text("Voga: $spm", style: const TextStyle(color: Color(0xFF9CB4BA), fontSize: 11)),
                              ),
                            ],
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
              if (_timer == null && _tempoAtual.inSeconds > 0) ...[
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

  void _showCompletionDialog() {
    final analyzer = context.read<ImprovedMovementAnalyzer>();
    final minutos = _tempoAtual.inMinutes;
    final segundos = _tempoAtual.inSeconds % 60;
    final tempoFinalStr = "${minutos.toString().padLeft(2, '0')}:${segundos.toString().padLeft(2, '0')}";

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
              Text('Distância: ${context.read<GPSController>().distanciaTotal.toStringAsFixed(0)}m', style: const TextStyle(color: Color(0xFF9CB4BA))),
              Text('Remadas: ${analyzer.totalStrokes}', style: const TextStyle(color: Color(0xFF9CB4BA))),
              Text('Tempo: $tempoFinalStr', style: const TextStyle(color: Color(0xFF9CB4BA))),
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
}
