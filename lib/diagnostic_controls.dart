import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'services/workout_diagnostic.dart';

PreferredSizeWidget? diagnosticIndicator(BuildContext context) {
  final recorder = context.watch<WorkoutDiagnostic?>();
  if (recorder == null || !recorder.active) return null;
  return AppBar(
    automaticallyImplyLeading: false,
    toolbarHeight: 26,
    backgroundColor: const Color(0xff173942),
    title: Text(recorder.error.isEmpty ? 'Diagnóstico ativo' : recorder.error,
        style: const TextStyle(color: Colors.white, fontSize: 13)),
  );
}

class DiagnosticSettings extends StatelessWidget {
  const DiagnosticSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final recorder = context.watch<WorkoutDiagnostic>();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: recorder.armed,
        onChanged: recorder.active ? null : recorder.arm,
        title: const Text('Gravar diagnóstico no próximo treino',
            style: TextStyle(color: Colors.white)),
        subtitle: const Text('Inclui aceleração e percurso GPS.',
            style: TextStyle(color: Colors.white70)),
      ),
      if (recorder.error.isNotEmpty)
        Text(recorder.error, style: const TextStyle(color: Colors.orange)),
      const DiagnosticShareButton(latest: true),
    ]);
  }
}

class DiagnosticShareButton extends StatelessWidget {
  const DiagnosticShareButton({super.key, this.latest = false});
  final bool latest;

  @override
  Widget build(BuildContext context) {
    final recorder = context.watch<WorkoutDiagnostic?>();
    if (recorder == null || (!latest && !recorder.active)) {
      return const SizedBox.shrink();
    }
    return TextButton(
      child: Text(
          latest ? 'Partilhar último diagnóstico' : 'Partilhar diagnóstico',
          style: const TextStyle(color: Color(0xffd4ef78))),
      onPressed: () async {
        try {
          final file = await recorder.latestFile();
          if (!context.mounted) return;
          if (file == null) {
            throw StateError('Ainda não há diagnóstico guardado.');
          }
          final box = context.findRenderObject() as RenderBox;
          await Share.shareXFiles([XFile(file.path)],
              subject: 'Diagnóstico de remo',
              sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size);
        } catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text('$error')));
          }
        }
      },
    );
  }
}
