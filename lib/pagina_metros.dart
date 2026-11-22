import 'dart:async';
import 'dart:math' as math;
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'exp_gps.dart';
import 'movement_analyzer.dart';
import 'heart_rate_controller.dart';
import 'custom_widgets.dart';
import 'diagnostic_controls.dart';

class PaginaMetros extends StatefulWidget {
  final double metros;
  final Duration intervalo;

  const PaginaMetros({
    super.key,
    required this.metros,
    required this.intervalo,
  });

  @override
  State<PaginaMetros> createState() => _PaginaMetrosState();
}

class _PaginaMetrosState extends State<PaginaMetros> with WidgetsBindingObserver {
  int comeco = 3;
  Timer? _timer;
  late GPSController _gps;
  late ImprovedMovementAnalyzer _analyzer;
  bool _starting = false;
  int _startRequest = 0;

  bool _isDescanso = false;
  final Stopwatch _relogioDescanso = clock.stopwatch();
  Duration get _tempoRestanteDescanso {
    final restante = _restDuration - _relogioDescanso.elapsed;
    return restante.isNegative ? Duration.zero : restante;
  }

  late double _workMetros;
  late Duration _restDuration;

  DateTime? _horaQueComecou;
  Duration _tempoAcumuladoAntesDaPausa = Duration.zero;
  Duration _tempoAtual = Duration.zero;

  int _serieAtual = 1;

  @override
  void initState() {
    super.initState();
    _gps = context.read<GPSController>();
    _analyzer = context.read<ImprovedMovementAnalyzer>();
    _workMetros = widget.metros;
    _restDuration = widget.intervalo;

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
      if (_horaQueComecou != null) {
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
      _horaQueComecou = null;
      _tempoAcumuladoAntesDaPausa = Duration.zero;
      _tempoAtual = Duration.zero;
      comeco = 3;
      _serieAtual = 1;
    });
  }

  void _editMeters() {
    if (_timer != null && _timer!.isActive) return;
    final controller = TextEditingController(text: _workMetros.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF071E27),
        title: const Text("Editar Distância de Trabalho (m)", style: TextStyle(color: Color(0xFFF4F8F7))),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Color(0xFFF4F8F7)),
          decoration: const InputDecoration(
            labelText: "Metros",
            labelStyle: TextStyle(color: Color(0xFF9CB4BA)),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF24434D))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar", style: TextStyle(color: Color(0xFF9CB4BA))),
          ),
          TextButton(
            onPressed: () {
              final m = double.tryParse(controller.text);
              if (m != null && m.isFinite && m > 0) {
                setState(() {
                  _workMetros = m;
                });
              }
              Navigator.pop(context);
            },
            child: const Text("Guardar", style: TextStyle(color: Color(0xFFD4EF78))),
          ),
        ],
      ),
    );
  }

  void _editRestDuration() {
    if (_timer != null && _timer!.isActive) return;
    final minController = TextEditingController(text: _restDuration.inMinutes.toString());
    final secController = TextEditingController(text: (_restDuration.inSeconds % 60).toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF071E27),
        title: const Text("Editar Descanso", style: TextStyle(color: Color(0xFFF4F8F7))),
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
              setState(() {
                _restDuration = Duration(minutes: m, seconds: s);
              });
              Navigator.pop(context);
            },
            child: const Text("Guardar", style: TextStyle(color: Color(0xFFD4EF78))),
          ),
        ],
      ),
    );
  }

  // --- GATILHO AUTOMÁTICO: DISTÂNCIA ---
  void _startTimer() {
    if (_timer != null && _timer!.isActive) return;

    _horaQueComecou = DateTime.now();
    _gps.iniciarTracking(_analyzer, hrController: context.read<HeartRateController>());
    context.read<ImprovedMovementAnalyzer>().startRecording();
    _analyzer.diagnostic?.phase('work', series:_serieAtual, mode:'distance');

    _timer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final currentGps = context.read<GPSController>();
      final agora = DateTime.now();

      if (!_isDescanso) {
        // TRABALHO: Contar o tempo normalmente
        setState(() {
          _tempoAtual = _tempoAcumuladoAntesDaPausa + agora.difference(_horaQueComecou!);
        });

        // GATILHO 1: Atingiu os metros alvo?
        if (currentGps.distanciaTotal >= _workMetros) {
          _stopTimer();
          if (_restDuration.inSeconds > 0) {
            // Entrar em descanso
            setState(() {
              _isDescanso = true;
              _relogioDescanso.reset();
            });
            _startDescansoTimer();
          } else {
            _showCompletionDialog();
          }
        }
      }
    });
  }

  void _startDescansoTimer() {
    _analyzer.diagnostic?.phase('rest',series:_serieAtual);
    _relogioDescanso.start();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (_tempoRestanteDescanso > Duration.zero) {
        setState(() {});
        return;
      }
      timer.cancel();
      _timer = null;
      _relogioDescanso.stop();
      _gps.resetSerie();
      setState(() {
        _isDescanso = false;
        _serieAtual++;
        _tempoAcumuladoAntesDaPausa = Duration.zero;
        _tempoAtual = Duration.zero;
      });
      _startTimer();
    });
  }

  void _startWork() async {
    if (_starting) return;
    if (_timer != null && _timer!.isActive) {
      _stopTimer();
      return;
    }

    if (_isDescanso) {
      _startDescansoTimer();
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
    _relogioDescanso.stop();
    setState(() {
      if (_horaQueComecou != null && !_isDescanso) {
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
              Text('Distância Total: ${gps.distanciaSessao.toStringAsFixed(0)}m', style: const TextStyle(color: Color(0xFF9CB4BA))),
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
    final tempoExibido = _isDescanso ? _tempoRestanteDescanso : _tempoAtual;
    final minutos = tempoExibido.inMinutes;
    final segundos = tempoExibido.inSeconds % 60;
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
                'Distance intervals',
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
                'Find your rhythm (Tap cards to edit).',
                style: TextStyle(
                  color: Color(0xFF9CB4BA),
                  fontSize: 13,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(height: 14),
              // Work distance & Rest summary cards (Clickable)
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _editMeters,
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
                                Text('Work distance', style: TextStyle(color: Color(0xFF9CB4BA), fontSize: 11)),
                                Icon(Icons.edit, color: Color(0xFFD4EF78), size: 14),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${_workMetros.toStringAsFixed(0)}m",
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
                      onTap: _editRestDuration,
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
                            _isDescanso ? "REST" : "REMAINING",
                            style: TextStyle(
                              color: _isDescanso ? Colors.orangeAccent : const Color(0xFFD4EF78),
                              fontSize: 13,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Selector<GPSController, double>(
                            selector: (_, g) => g.distanciaTotal,
                            builder: (_, distanciaTotal, __) {
                              double metrosRestantes = math.max(0, _workMetros - distanciaTotal);
                              return Text(
                                _isDescanso ? "${_tempoRestanteDescanso.inSeconds}s" : "${metrosRestantes.toStringAsFixed(0)}m",
                                style: const TextStyle(
                                  color: Color(0xFFF4F8F7),
                                  fontSize: 40,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -2,
                                ),
                              );
                            },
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
