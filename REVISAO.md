# Revisão técnica — 2026-11-18

## Revisão da implementação

O plano em [humano.md](humano.md) assinala as tarefas técnicas da fase 0. O modelo do telemóvel está identificado como Samsung Galaxy S22 pelo autor. As horas continuam por preencher. As fases 1–13 constituem o plano de trabalho.

- GPS. A permissão permite iniciar o relógio e a cadência enquanto se aguarda a primeira posição. A receção de posições atrasadas, a perda de sinal e a incerteza de ambas as posições são cobertas por replay. A interface indica quando o GPS deixou de detetar movimento. O cronómetro de trabalho continua até à pausa manual ou ao fim da fase.
- Séries. O descanso por distância usa o tempo transcorrido, suspende a contagem durante uma pausa manual e inicia a série seguinte no primeiro callback após o prazo. O resumo mostra a distância de toda a sessão. Nas séries por tempo, o descanso interrompe a recolha GPS e a série seguinte parte de uma nova referência. Descanso zero passa diretamente ao trabalho seguinte. Nos três modos, repor a sessão invalida um pedido de arranque pendente.
- Armazenamento. Enquanto a sessão existe em memória, uma pausa ou exportação tenta reparar as escritas falhadas. A reparação usa um ficheiro temporário completo antes de substituir o diário. O teste provoca uma falha no sistema de ficheiros, confirma que um ponto posterior mantém o aviso e verifica o conteúdo após reparar e gravar outro ponto. A leitura de um diário com a última linha truncada preserva os pontos anteriores. Falta acesso ao histórico na aplicação e uma sessão sem posições aceites continua sem diário.
- Banda cardíaca. Cinco segundos sem uma nova medição válida expiram o BPM para o mostrador e a recolha GPS. Este prazo operacional tolera notificações perdidas. Foram testados renovação, dados incompletos e leitura após silêncio. A reconexão com hardware continua por validar.

Na versão 1.0.0+1, `flutter analyze --no-pub` terminou sem diagnósticos e `flutter test --no-pub` aprovou 46 testes. Os 13 novos casos estão em [GPS e persistência](test/gps_journal_test.dart), [frequência cardíaca](test/heart_rate_controller_test.dart) e [ecrãs de treino](test/training_screens_test.dart). O APK debug compilou. Num emulador Pixel 3a com Android 14 e permissões concedidas, os três modos abriram, iniciaram e pausaram.

Um treino livre com posições simuladas abriu o seletor de partilha do Android. O TCX exportado passou a validação local com os esquemas da Garmin. O exportador preserva no diário os dados originais e omite do XML o BPM e a cadência que excedam os limites dos respetivos campos. [Training Center Database v2](https://www8.garmin.com/xmlschemas/TrainingCenterDatabasev2.xsd) e [Activity Extension v2](https://www8.garmin.com/xmlschemas/ActivityExtensionv2.xsd).

Continuam em aberto a recuperação pela interface, os metadados sem GPS, a coerência de tempos entre os três modos e o TCX, e os ensaios em água e de autonomia. O teste TCX verifica segmentos e totais de um exemplo. Faltam importação externa, ensaios com banda física, produção Android e iOS. O [backlog](MELHORIAS.md) mantém os critérios de cada item.

## Parecer e âmbito em 2026-11-15

O estado atual não sustenta lançamento comercial. É uma base para piloto controlado após resolver recuperação e consistência dos temporizadores.
Foram inspecionados sensores, GPS, BLE, armazenamento, exportação, ecrãs e configuração Android/iOS. Não foi feita auditoria jurídica, ensaio de segurança especializado ou pesquisa de mercado. A ausência de um problema identificado não equivale a certificação.

## Evidências executadas

- flutter test: 33 testes aprovados em test/stroke_detector_test.dart e test/movement_analyzer_test.dart.
- flutter analyze: um diagnóstico info, curly_braces_in_flow_control_structures, em lib/exp_gps.dart:77; terminou com código 1. Não está totalmente limpo.
- Não foram executados nesta revisão build release, instalação em dispositivos, importação TCX em serviços externos, testes em água ou medições de bateria.
- O anterior registo de APK debug pertence à revisão histórica; não comprova a versão atual.

## Deteção de remadas

O núcleo usa aceleração horizontal assinada, removendo a projeção da gravidade. Fixa a direção após observar pelo menos dois segundos, aplica histerese recuperação/ataque e filtra intervalos.
Constantes atuais: 80 ms de suavização, 3 s de gravidade/DC, recuperação -0,12, ataque 0,30 m/s², intervalos 1000–6000 ms, cinco intervalos com média aparada e EMA 0,45.
A média da sessão pondera os intervalos pelo tempo. A cadência expira após seis segundos e falhas de amostragem superiores a 500 ms exigem recalibração.

Os testes incluem 12/20/30/40/48/54/60 SPM a 25/50/100 Hz, orientações, inclinação, vibração, ondas verticais, mudanças de cadência, pausa e dados inválidos.
Exigem validação física: ondulação horizontal, manobras, movimento do suporte, calibração inicial e resposta em arranques. A direção tem sinal arbitrário; não prova identificação física de drive/recovery.

## Correções já presentes no código

A lista antiga de problemas foi reconciliada com a implementação:
- resetSerie preserva pontos e distância da sessão nas séries por distância.
- Existe diário incremental JSONL; falta o fluxo de recuperação/histórico.
- Reconexão BLE redescobre características e reativa notificações.
- GPS integra velocidade aceite, rejeita saltos e tem watchdog de perda de sinal.
- Tempo ativo e distância têm contadores próprios; a semântica de pausa ainda diverge dos cronómetros.
- A interface horizontal tem ações de iniciar/pausar, voltar e exportar.
- TCX usa Sport="Other", distância acumulada e separação de segmentos.
- A configuração splash aponta para assets/app/icon.png.

Estas constatações são de código; não equivalem a validação completa em dispositivo.

## Lacunas e riscos registados em 2026-11-15

Ver [MELHORIAS.md](MELHORIAS.md) para a lista rastreável de ações e critérios.
Principais bloqueios: recuperação inacessível, assinatura debug, inconsistências de temporização, falta de testes dos restantes subsistemas e ausência de validação física.
Não existe timeout de frescura da medição cardíaca. Uma falha de gravação pode ser substituída pela limpeza do erro na próxima posição GPS. O armazenamento depende dos pontos GPS: sem pontos aceites, não preserva uma sessão autónoma com cadência, duração e configuração.

## Plano de validação física

Comparar cadência com contagem manual ou referência a 20, 24, 30 e 36 SPM; testar também os extremos suportados. Medir erro e atraso em arranque, mudança de ritmo e paragem. Repetir com ondulação, montagens e vários modelos de telemóvel.
Comparar distância/ritmo com referência independente. Testar sinal degradado, ponte, GPS desligado e recuperação.
Executar sessões completas nos três modos, pausa no descanso, várias séries, saída, morte do processo, bloqueio, chamada, permissões negadas, banda desligada e bateria reduzida.
Registar dispositivo, sistema, montagem, duração, condições, referência, erros e consumo. Definir limites de aceitação antes de avaliar os resultados.

## Histórico documental

A revisão de 2026-11-13 descrevia 27 testes e limite de 48 SPM, além de problemas entretanto corrigidos. Esta revisão substitui esse retrato por evidências atuais. Em 2026-11-15 GEMINI.md foi substituído por AGENTS.md.


## Validação da fase 0 — 2026-11-16

M18 concluído em 16 de novembro. Após a correção das chavetas em `processPosition`, a análise terminou sem problemas e os 33 testes passaram.

O autor registou a execução num Samsung Galaxy S22 em [humano.md](humano.md). Ficaram por registar as horas e por executar os ensaios em água, o build de produção e a validação iOS. O diagnóstico do ambiente indicava licenças Android pendentes e componentes de compilação Windows em falta.

## Ensaio em água de 2026-11-22

O TCX das 09h41 contém 3909 pontos em quatro segmentos, 12 203,5 m e 3882,986 s ativos em 4502,035 s decorridos. Três lacunas (205, 140 e 244 s) não acrescentaram distância. A causa das interrupções não ficou registada. Reconstruindo o tempo ativo pela regra de velocidade de exp_gps.dart, as séries indicadas pelo atleta abrangem cerca de 1584 e 1588 m no mesmo sentido, com vento e corrente contra segundo o atleta. A cadência atingiu 60 SPM aos 30:14 ativos após a terceira lacuna. Faltam contagem de referência, distância independente e identificação da montagem para quantificar o erro.
O atleta confirmou pausas manuais e voga próxima de 20 rem/min no final. Usando como aproximação ao cronómetro a soma das durações dos quatro Tracks (65:13), a Ponte de Santa Clara é cruzada aos 36:48 e 55:10. A até 25 m dos eixos cartografados do tabuleiro e passeios (OpenStreetMap, via 20001256), a cadência ficou em 27–28 e 29–30 rem/min. Todos os 15 pontos com pelo menos 40 rem/min da primeira série ocorreram fora da zona. Nos últimos 30 s das séries, as medianas foram 28 e 30. Os instantes dos botões e a aceleração bruta não constam do TCX.
Após o ensaio, o mostrador de voga passou a arrancar pela mediana de três intervalos. O parcial pode conservar a leitura por uma posição GPS quando a velocidade cai abaixo de 0,5 m/s e a posição ainda avança para além da incerteza horizontal. flutter analyze sem diagnósticos e 48 testes aprovados. Falta repetir em água.

### Diagnóstico de voga e parcial

Nos ajustes, a opção de diagnóstico arma uma única sessão. O JSONL local guarda amostras do acelerómetro, projeção e decisões do detector, posições GPS recebidas e descartadas, parcial e transições de fase com timestamps UTC. O resumo partilha o diagnóstico e os ajustes permitem recuperar o último ficheiro ao reabrir. O TCX mantém a exportação independente.
A suíte de 52 testes passou e o flutter analyze terminou sem diagnósticos. As regressões cobrem replay de duas fases sem GPS, igualdade de métricas com a captura ligada e desligada, GPS rejeitado e paragem, falha de escrita, reencontro do ficheiro e entrega ao canal móvel de partilha simulado. Falta medir o custo da captura e comparar os sinais com referência na água.
