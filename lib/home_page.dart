import 'package:flutter/material.dart';
import 'diagnostic_controls.dart';
import 'segunda_pagina.dart';
import 'pagina_metros.dart';
import 'just_row.dart';
import 'movement_analyzer.dart';
import 'heart_rate_controller.dart';
import 'custom_widgets.dart';
import 'package:provider/provider.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  void _openSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF071E27),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: const SingleChildScrollView(
          child: CalibracaoMenu(),
        ),
      ),
    );
  }

  void _openTimeIntervals(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SegundaPagina(
          tempo: Duration(minutes: 2),
          intervalo: Duration(minutes: 1),
        ),
      ),
    );
  }

  void _openDistanceIntervals(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PaginaMetros(
          metros: 500,
          intervalo: Duration(minutes: 1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071E27),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Section com Imagem e Gradiente
              Container(
                width: double.infinity,
                height: 389,
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        'assets/app/remo_capa.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: const Alignment(0.50, 0.00),
                            end: const Alignment(0.50, 1.00),
                            colors: [
                              const Color(0x80071E27),
                              const Color(0x28071E27),
                              const Color(0x70071E27),
                              const Color(0xFF071E27),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Top App Bar / Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.rowing, color: Color(0xFFF4F8F7), size: 25),
                              const SizedBox(width: 9),
                              const Text(
                                'VOGA',
                                style: TextStyle(
                                  color: Color(0xFFF4F8F7),
                                  fontSize: 21,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 3,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () => _openSettings(context),
                            child: Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: ShapeDecoration(
                                color: const Color(0xA60A2738),
                                shape: RoundedRectangleBorder(
                                  side: const BorderSide(
                                    width: 1,
                                    color: Color(0x30B9D4DB),
                                  ),
                                  borderRadius: BorderRadius.circular(100),
                                ),
                              ),
                              child: Row(
                                children: const [
                                  Icon(Icons.tune, color: Color(0xFFF4F8F7), size: 17),
                                  SizedBox(width: 7),
                                  Text(
                                    'Settings',
                                    style: TextStyle(
                                      color: Color(0xFFF4F8F7),
                                      fontSize: 12,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Hero Text
                    Positioned(
                      left: 24,
                      top: 215,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 20,
                                height: 2,
                                decoration: const BoxDecoration(color: Color(0xFFD4EF78)),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'ROWING TRACKER',
                                style: TextStyle(
                                  color: Color(0xFFD4EF78),
                                  fontSize: 11,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const SizedBox(
                            width: 354,
                            child: Text(
                              'Your pace. Your route. Your progress.',
                              style: TextStyle(
                                color: Color(0xFFC4D5D8),
                                fontSize: 14,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w400,
                                height: 1.50,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Body Content
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Start rowing',
                      style: TextStyle(
                        color: Color(0xFFF4F8F7),
                        fontSize: 20,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.50,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Card 1: Just Row (Highlighted)
                    GestureDetector(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const JustRow()));
                      },
                      child: Container(
                        width: double.infinity,
                        height: 96,
                        padding: const EdgeInsets.all(18),
                        decoration: ShapeDecoration(
                          color: const Color(0xFFD4EF78),
                          shape: RoundedRectangleBorder(
                            side: const BorderSide(
                              width: 1,
                              color: Color(0xFFD4EF78),
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: ShapeDecoration(
                                color: const Color(0xFFBDD76A),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Icon(Icons.play_arrow, color: Color(0xFF132C29), size: 24),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Text(
                                    'Just row',
                                    style: TextStyle(
                                      color: Color(0xFF132C29),
                                      fontSize: 21,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Start now no limits.',
                                    style: TextStyle(
                                      color: Color(0xFF39523A),
                                      fontSize: 12,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios, color: Color(0xFF132C29), size: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Card 2: Time intervals
                    GestureDetector(
                      onTap: () => _openTimeIntervals(context),
                      child: Container(
                        width: double.infinity,
                        height: 96,
                        padding: const EdgeInsets.all(18),
                        decoration: ShapeDecoration(
                          color: const Color(0xFF102E38),
                          shape: RoundedRectangleBorder(
                            side: const BorderSide(
                              width: 1,
                              color: Color(0xFF24434D),
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: ShapeDecoration(
                                color: const Color(0xFF1B3C46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Icon(Icons.timer, color: Color(0xFFF4F8F7), size: 24),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Text(
                                    'Time intervals',
                                    style: TextStyle(
                                      color: Color(0xFFF4F8F7),
                                      fontSize: 17,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Set your work and rest times.',
                                    style: TextStyle(
                                      color: Color(0xFF9CB4BA),
                                      fontSize: 12,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios, color: Color(0xFF9CB4BA), size: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Card 3: Distance intervals
                    GestureDetector(
                      onTap: () => _openDistanceIntervals(context),
                      child: Container(
                        width: double.infinity,
                        height: 96,
                        padding: const EdgeInsets.all(18),
                        decoration: ShapeDecoration(
                          color: const Color(0xFF102E38),
                          shape: RoundedRectangleBorder(
                            side: const BorderSide(
                              width: 1,
                              color: Color(0xFF24434D),
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: ShapeDecoration(
                                color: const Color(0xFF1B3C46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Icon(Icons.straighten, color: Color(0xFFF4F8F7), size: 24),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Text(
                                    'Distance intervals',
                                    style: TextStyle(
                                      color: Color(0xFFF4F8F7),
                                      fontSize: 17,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Train by distance with intervals',
                                    style: TextStyle(
                                      color: Color(0xFF9CB4BA),
                                      fontSize: 12,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios, color: Color(0xFF9CB4BA), size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- CALIBRATION & SETTINGS MENU ---
class CalibracaoMenu extends StatelessWidget {
  const CalibracaoMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final analyzer = context.watch<ImprovedMovementAnalyzer>();

    String sensitivityLabel = 'Medium';
    if (analyzer.driveThreshold < 0.2) {
      sensitivityLabel = 'High';
    } else if (analyzer.driveThreshold > 0.45) {
      sensitivityLabel = 'Low';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Settings",
              style: TextStyle(
                color: Color(0xFFF4F8F7),
                fontSize: 26,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
                letterSpacing: -0.60,
              ),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: ShapeDecoration(
                color: const Color(0xFF1B3C46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              child: IconButton(
                icon: const Icon(Icons.close, color: Color(0xFFF4F8F7), size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Bluetooth Strap Card
        Consumer<HeartRateController>(
          builder: (context, hr, child) {
            return Row(
              children: [
                Container(
                  width: 42,
                  height: 48,
                  decoration: ShapeDecoration(
                    color: const Color(0xFF1B3C46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Icon(
                    hr.isConnected ? Icons.favorite : Icons.bluetooth,
                    color: hr.isConnected ? Colors.redAccent : const Color(0xFF9CB4BA),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bluetooth strap',
                        style: TextStyle(
                          color: Color(0xFFF4F8F7),
                          fontSize: 16,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hr.isConnected ? "${hr.connectedDeviceName} (${hr.heartRate > 0 ? '${hr.heartRate} BPM' : 'sem medição'})" : 'Not connected',
                        style: const TextStyle(
                          color: Color(0xFF9CB4BA),
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => showBluetoothDialog(context),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: ShapeDecoration(
                      color: const Color(0xFFD4EF78),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        hr.isConnected ? 'Disconnect' : 'Connect',
                        style: const TextStyle(
                          color: Color(0xFF132C29),
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        const Divider(color: Color(0xFF24434D), height: 1),
        const SizedBox(height: 24),

        const DiagnosticSettings(),
        // Stroke Sensitivity Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Stroke sensitivity',
              style: TextStyle(
                color: Color(0xFFF4F8F7),
                fontSize: 16,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
            Text(
              sensitivityLabel,
              style: const TextStyle(
                color: Color(0xFFD4EF78),
                fontSize: 13,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Slider(
          value: analyzer.driveThreshold,
          min: 0.05,
          max: 0.8,
          divisions: 15,
          activeColor: const Color(0xFFD4EF78),
          inactiveColor: const Color(0xFF24434D),
          label: analyzer.driveThreshold.toStringAsFixed(2),
          onChanged: (double value) {
            analyzer.updateThreshold(value);
          },
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'High',
              style: TextStyle(
                color: Color(0xFF9CB4BA),
                fontSize: 12,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
            Text(
              'Low',
              style: TextStyle(
                color: Color(0xFF9CB4BA),
                fontSize: 12,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Live acceleration debug card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF102E38),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: analyzer.magnitude > analyzer.driveThreshold ? const Color(0xFFD4EF78) : const Color(0xFF24434D)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Aceleração Axial Atual:", style: TextStyle(color: Color(0xFF9CB4BA), fontSize: 13)),
              Text(
                analyzer.isRecording && analyzer.isWorking
                    ? "${analyzer.magnitude.toStringAsFixed(2)} m/s²"
                    : "Sem medição",
                style: const TextStyle(color: Color(0xFFF4F8F7), fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}

// --- WIDGET AUXILIAR: DurationFormField ---
class DurationFormField extends StatefulWidget {
  final String label;
  final Function(Duration?) onChanged;

  const DurationFormField({super.key, required this.label, required this.onChanged});

  @override
  State<DurationFormField> createState() => _DurationFormFieldState();
}

class _DurationFormFieldState extends State<DurationFormField> {
  final _min = TextEditingController();
  final _sec = TextEditingController();

  @override
  void dispose() {
    _min.dispose();
    _sec.dispose();
    super.dispose();
  }

  void _update() {
    final m = int.tryParse(_min.text) ?? 0;
    final s = int.tryParse(_sec.text) ?? 0;
    widget.onChanged(Duration(minutes: m, seconds: s));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: const TextStyle(fontSize: 14, color: Color(0xFF9CB4BA))),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: TextField(
              controller: _min,
              style: const TextStyle(color: Color(0xFFF4F8F7)),
              decoration: const InputDecoration(
                labelText: "Min",
                labelStyle: TextStyle(color: Color(0xFF9CB4BA)),
                border: OutlineInputBorder(),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF24434D))),
              ),
              keyboardType: TextInputType.number,
              onChanged: (_) => _update()
            )),
            const SizedBox(width: 10),
            Expanded(child: TextField(
              controller: _sec,
              style: const TextStyle(color: Color(0xFFF4F8F7)),
              decoration: const InputDecoration(
                labelText: "Seg",
                labelStyle: TextStyle(color: Color(0xFF9CB4BA)),
                border: OutlineInputBorder(),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF24434D))),
              ),
              keyboardType: TextInputType.number,
              onChanged: (_) => _update()
            )),
          ],
        ),
      ],
    );
  }
}
