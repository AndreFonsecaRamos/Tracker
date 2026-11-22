# Instruções para Codex e outros agentes

## Âmbito e fontes

Aplicam-se a este repositório. Ler [CONSTITUTION.md](CONSTITUTION.md), [REVISAO.md](REVISAO.md) e [MELHORIAS.md](MELHORIAS.md) antes de alterar comportamento de treino.
Este documento substitui GEMINI.md desde 2026-11-15 e conserva a memória técnica relevante. O código e verificações atuais prevalecem sobre afirmações históricas de conclusão.

## Forma de trabalhar

- Preservar alterações locais preexistentes; não reverter trabalho alheio.
- Separar lógica numérica, ciclo de sessão e apresentação.
- Documentar a razão física ou operacional das constantes.
- Não prometer precisão, imunidade à ondulação ou continuidade em segundo plano sem evidência física.
- Alterações de sensores, armazenamento e ciclos assíncronos exigem testes de regressão pertinentes.
- Executar flutter analyze e flutter test após alterações funcionais; indicar exatamente o que não foi validado.
- Atualizar o backlog e a revisão quando houver evidências novas. Não marcar tarefas concluídas apenas por existir parte da implementação.
- Em alterações exclusivamente documentais, verificar referências e coerência com o código; não é necessário repetir testes funcionais.

## Arquitetura atual

- Flutter/Dart e Provider/ChangeNotifier.
- lib/stroke_detector.dart: núcleo numérico independente de widgets.
- lib/movement_analyzer.dart: adaptação do acelerómetro, pedido de 50 Hz, watchdog e notificações limitadas.
- lib/exp_gps.dart: GPS, métricas, segmentação, gravação e encaminhamento da exportação.
- lib/heart_rate_controller.dart: scan, descoberta de serviço/característica, notificações e reconexão BLE.
- lib/services/workout_store.dart: diário JSONL incremental; listagem ainda sem consumidor na interface.
- lib/services/tcx_export_service.dart: construção do XML e partilha TCX.
- lib/models/training_point.dart: ponto de treino persistido.
- lib/just_row.dart, lib/segunda_pagina.dart e lib/pagina_metros.dart: modos de treino; lógica de sessão ainda duplicada.

## Memória dos algoritmos

A magnitude da aceleração menos gravidade perde o sinal horizontal e atenua o movimento útil. Preservar projeção horizontal assinada e direção fixa durante cada calibração.
O detector usa suavização de 80 ms, gravidade/DC de 3 s, calibração inicial de pelo menos 2 s, recuperação -0,12 e ataque 0,30 m/s². Intervalos aceites: 1000–6000 ms, janela de cinco intervalos aparada e EMA 0,45. A média da sessão usa todos os intervalos válidos; pausas não entram nessa média. Cadência expira após seis segundos. Lacunas de amostragem superiores a 500 ms reiniciam calibração.

O limite anterior de 1250 ms/48 SPM é histórico. O código e os testes atuais suportam até 60 SPM; isto é uma escolha técnica, não um máximo fisiológico demonstrado.

GPS: janela de 2 s, dupla EMA 0,55/0,35 normalizada pelo intervalo; precisão máxima 15 m, interrupção após 5 s, teto técnico de velocidade 12 m/s e limiar de movimento 0,5 m/s. A distância integra a velocidade aceite. Não reintroduzir acumulação por jitter parado, referência em pontos rejeitados ou ligação artificial de trajetos após falhas.

## Regressões a evitar

- Dupla contagem de remadas e atraso excessivo de ritmo.
- Limpar o histórico completo ao iniciar uma nova série: usar resetSerie para métricas da série.
- Reconectar BLE sem redescobrir características e reativar notificações.
- Timers/subscrições ativos depois de dispose.
- Declarar recuperação completa quando apenas existe gravação incremental.
- Mostrar mensagens que afirmam uma pausa que os cronómetros não executaram.

## Validação conhecida

Em 2026-11-18 passaram 46 testes e flutter analyze terminou sem diagnósticos. O APK debug abriu num emulador Android 14. O autor registou anteriormente um ensaio num Samsung Galaxy S22. Os ensaios em água, a versão de produção e a validação iOS continuam pendentes. Consultar REVISAO.md e MELHORIAS.md para evidências e critérios de lançamento.
