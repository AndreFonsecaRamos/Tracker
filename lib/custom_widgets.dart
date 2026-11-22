import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'heart_rate_controller.dart';
import 'movement_analyzer.dart';
import 'exp_gps.dart';

/// 1. CARTÃO DE ESTATÍSTICA (Efeito PM5 - Grande e Legível para os ecrãs normais)
class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color baseColor;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    this.baseColor = Colors.blue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: 0.1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: baseColor.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 32, 
              fontWeight: FontWeight.bold,
              color: baseColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// 2. BARRA DE BOTÕES DE CONTROLO
class ControlButtons extends StatelessWidget {
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onReset;

  const ControlButtons({
    super.key,
    required this.onStart,
    required this.onStop,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildButton(Icons.play_arrow, 'Start', Colors.green, onStart),
        _buildButton(Icons.pause, 'Stop', Colors.orange, onStop),
        _buildButton(Icons.refresh, 'Reset', Colors.red, onReset),
      ],
    );
  }

  Widget _buildButton(IconData icon, String label, Color color, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 24),
      label: Text(label, style: const TextStyle(fontSize: 16)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

/// 3. O MODO PM5 (O Monitor Gigante para o modo Horizontal)
class PM5Monitor extends StatelessWidget {
  final VoidCallback? onToggle, onBack, onExport;
  final bool isRunning;
  final String tempo;
  final String spm;
  final String parcial;
  final String distancia;
  final int serieAtual;
  final String averageParcial;
  final int heartRate;

  const PM5Monitor({
    this.onToggle, this.onBack, this.onExport, this.isRunning = false,
    super.key,
    required this.tempo,
    required this.spm,
    required this.parcial,
    required this.distancia,
    this.serieAtual = 1,
    this.averageParcial = "--:--",
    this.heartRate = 0,
  });

  @override
  Widget build(BuildContext context) {
    // Fundo cinza claro com letras pretas é o melhor para ler ao sol
    return Container(
      color: const Color(0xFFE0E0E0),
      padding: const EdgeInsets.all(8.0),
      child: Column(
        children: [
          SafeArea(bottom: false, child: Row(children: [
            IconButton(tooltip: 'Voltar', onPressed: onBack, icon: const Icon(Icons.arrow_back)),
            TextButton.icon(onPressed: onToggle,
              icon: Icon(isRunning ? Icons.pause : Icons.play_arrow),
              label: Text(isRunning ? 'Pausa' : 'Iniciar')),
            IconButton(tooltip: 'Guardar e exportar', onPressed: onExport, icon: const Icon(Icons.save_alt)),
            const Expanded(child: TrainingStatus()),
          ])),
          // ---------------------------------------------------------
          // LINHA SUPERIOR: Tempo, Voga e Frequência Cardíaca (HR)
          // ---------------------------------------------------------
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Expanded(child: _buildPM5Block("TIME", tempo, isGiant: false)),
                Container(width: 4, color: Colors.black), // Divisória Vertical
                Expanded(child: _buildPM5Block("S/M", spm, isGiant: false)),
                Container(width: 4, color: Colors.black), // Divisória Vertical
                Expanded(child: _buildPM5Block("HR", heartRate > 0 ? heartRate.toString() : "--", isGiant: false)),
              ],
            ),
          ),
          
          Container(height: 4, color: Colors.black), // Divisória Horizontal
          
          // ---------------------------------------------------------
          // MEIO: Parcial /500m (O mais importante, gigante no meio)
          // ---------------------------------------------------------
          Expanded(
            flex: 3,
            child: _buildPM5Block("/500m", parcial, isGiant: true, forceCenter: true),
          ),
          
          Container(height: 4, color: Colors.black), // Divisória Horizontal
          
          // ---------------------------------------------------------
          // LINHA INFERIOR: Distância e Average Pace
          // ---------------------------------------------------------
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Expanded(child: _buildPM5Block("METERS", distancia, isGiant: false)),
                Container(width: 4, color: Colors.black),
                Expanded(child: _buildPM5Block("SÉRIE", serieAtual.toString(), isGiant: false)),
                Container(width: 4, color: Colors.black),
                Expanded(child: _buildPM5Block("AVE /500m", averageParcial, isGiant: false)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // A "Fábrica" de blocos do PM5
  Widget _buildPM5Block(String label, String value, {bool isGiant = false, bool forceCenter = false}) {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, // O Rótulo fica à esquerda
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.bold),
          ),
          
          // O Valor estica-se
          Expanded(
            child: Container(
              width: double.infinity, 
              alignment: Alignment.center, 
              child: FittedBox(
                fit: BoxFit.scaleDown, 
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: isGiant ? 90 : 60, 
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 4. DIÁLOGO DE CONEXÃO BLUETOOTH (Banda Cardíaca)
void showBluetoothDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Connect Heart rate monitor'),
      content: Consumer<HeartRateController>(
        builder: (context, hr, child) {
          return SizedBox(
            width: double.maxFinite,
            height: 300,
            child: Column(
              children: [
                if (hr.isConnected)
                  ListTile(
                    leading: const Icon(Icons.favorite, color: Colors.red),
                    title: Text(hr.connectedDeviceName),
                    subtitle: Text(hr.heartRate > 0 ? 'Ligado (${hr.heartRate} BPM)' : 'Ligado · sem medição'),
                    trailing: TextButton(
                      onPressed: () => hr.disconnect(),
                      child: const Text('Disconnect'),
                    ),
                  )
                else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(hr.isScanning ? 'Searching...' : 'Found:'),
                      ElevatedButton(
                        onPressed: hr.isScanning ? () => hr.stopScan() : () => hr.startScan(),
                        child: Text(hr.isScanning ? 'Stop' : 'Search'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: hr.scanResults.isEmpty
                        ? Center(child: Text(hr.isScanning ? 'Search heart rate monitors...' : 'No match found.'))
                        : ListView.builder(
                            itemCount: hr.scanResults.length,
                            itemBuilder: (context, index) {
                              final result = hr.scanResults[index];
                              final name = result.device.platformName.isNotEmpty ? result.device.platformName : result.device.remoteId.toString();
                              return ListTile(
                                leading: const Icon(Icons.bluetooth),
                                title: Text(name),
                                subtitle: Text(result.device.remoteId.toString()),
                                trailing: ElevatedButton(
                                  onPressed: () {
                                    hr.connectToDevice(result.device);
                                  },
                                  child: const Text('Connect'),
                                ),
                              );
                            },
                          ),
                  ),
                ],
                if (hr.errorMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(hr.errorMessage, style: const TextStyle(color: Colors.red)),
                  ),
              ],
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
/// Distinguish sensor failure/calibration from a genuine zero cadence.
class TrainingStatus extends StatelessWidget {
  const TrainingStatus({super.key});
  @override
  Widget build(BuildContext context) => Consumer2<ImprovedMovementAnalyzer, GPSController>(
    builder: (_, analyzer, gps, __) {
      final message = gps.erro.isNotEmpty ? gps.erro
        : analyzer.errorMessage.isNotEmpty ? analyzer.errorMessage
        : gps.sinalPerdido ? 'GPS sem sinal'
        : gps.emPausaAutomatica ? 'GPS sem movimento'
        : analyzer.getMovementStatus();
      return Text(message, maxLines: 2, overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center, style: const TextStyle(fontSize: 12));
    });
}
