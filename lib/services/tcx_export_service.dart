import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/training_point.dart';

class TcxExportService {
  static String buildXml({required List<Pontodetreino> sessaoAtual, required double distanciaTotal}) {
    if (sessaoAtual.isEmpty) throw ArgumentError('No training points');
      final buffer = StringBuffer();
      buffer.write('''<?xml version="1.0" encoding="UTF-8"?>
<TrainingCenterDatabase xmlns="http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2">
  <Activities>
    <Activity Sport="Other">
      <Id>${sessaoAtual.first.tempo.toUtc().toIso8601String()}</Id>
      <Lap StartTime="${sessaoAtual.first.tempo.toUtc().toIso8601String()}">
        <TotalTimeSeconds>${sessaoAtual.last.tempoAtivo.toStringAsFixed(3)}</TotalTimeSeconds>
        <DistanceMeters>${distanciaTotal.toStringAsFixed(1)}</DistanceMeters>
        <Calories>0</Calories>
        <Intensity>Active</Intensity>
        <TriggerMethod>Manual</TriggerMethod>
        <Track>''');

      int? previousSegment;
      for (var ponto in sessaoAtual) {
        if (previousSegment != null && previousSegment != ponto.segmento) {
          buffer.write('</Track><Track>');
        }
        previousSegment = ponto.segmento;
        buffer.write('''
          <Trackpoint>
            <Time>${ponto.tempo.toUtc().toIso8601String()}</Time>
            <Position>
              <LatitudeDegrees>${ponto.lat}</LatitudeDegrees>
              <LongitudeDegrees>${ponto.long}</LongitudeDegrees>
            </Position>
            <DistanceMeters>${ponto.distanciaAcumulada.toStringAsFixed(3)}</DistanceMeters>''');
        // TCX uses a positive byte for BPM. BLE also supports 16-bit values.
        if (ponto.frequenciaCardiaca > 0 && ponto.frequenciaCardiaca <= 255) {
          buffer.write('''
            <HeartRateBpm>
              <Value>${ponto.frequenciaCardiaca}</Value>
            </HeartRateBpm>''');
        }
        if (ponto.cadencia >= 0 && ponto.cadencia <= 254) {
          buffer.write('<Cadence>${ponto.cadencia}</Cadence>');
        }
        buffer.write('''
            <Extensions>
              <TPX xmlns="http://www.garmin.com/xmlschemas/ActivityExtension/v2">
                <Speed>${ponto.velocidade}</Speed>
              </TPX>
            </Extensions>
          </Trackpoint>''');
      }

      buffer.write('''
        </Track>
      </Lap>
    </Activity>
  </Activities>
</TrainingCenterDatabase>''');

    return buffer.toString();
  }

  static Future<String?> exportarTreinoTCX({
    required List<Pontodetreino> sessaoAtual,
    required double distanciaTotal,
  }) async {
    debugPrint("🚣 EXPORT SERVICE: sessaoAtual tem ${sessaoAtual.length} pontos");

    if (sessaoAtual.isEmpty) {
      return "Sem dados GPS para exportar. Verifica se o GPS teve sinal durante o treino.";
    }

    try {
      final xml = buildXml(sessaoAtual: sessaoAtual, distanciaTotal: distanciaTotal);
      final directory = await getTemporaryDirectory();
      final dataStr = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '')
          .split('.')
          .first;
      final file = File('${directory.path}/Treino_Rowing_$dataStr.tcx');
      await file.writeAsString(xml);

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/vnd.garmin.tcx+xml')],
        text: 'O meu treino de Remo!',
        subject: 'Treino de Remo',
      );
      
      return null; // Sucesso
    } catch (e) {
      return "Erro ao exportar: $e";
    }
  }
}
