# Melhorias e critérios de lançamento

Atualizado em 2026-11-18. P0 bloqueia distribuição comercial. P1 requer resolução ou limitação explícita antes do lançamento. P2 cobre manutenção e acabamento. A última coluna contém os critérios de conclusão.

| ID | Prioridade | Ação / evidência atual | Critério de conclusão |
|---|---|---|---|
| M01 | P0 | Criar histórico, recuperação e reexportação; WorkoutStore.list não é utilizado na UI. | Após terminar ou matar o processo, abrir a app, encontrar o treino e exportar os pontos preservados; testar última linha truncada. |
| M02 | P0 | Concluir identidade e assinatura de produção; Android usa com.example.remo e debug. | Identificadores definitivos, assinatura de produção configurada sem segredos no repositório e artefactos release instalados/validados. |
| M03 | P1 | Parcial. A interface distingue GPS sem movimento de pausa manual. Falta unificar os tempos de ecrã, resumo e exportação. | Regras documentadas e testes demonstram coerência entre ecrã, resumo e TCX nos três modos. |
| M04 | P1 | Descanso por distância corrigido com relógio e pausa explícita. O próximo callback após expirar inicia a série seguinte. Teste de widget cobre pausa e retoma. Falta ensaio de suspensão no telemóvel. | Duração baseada em relógio/prazo e comportamento definido após suspensão, sem prolongamento por callbacks perdidos. |
| M05 | P1 | Definir continuidade/recuperação em segundo plano; atualmente existe sobretudo aviso. | Matriz Android/iOS para bloqueio, chamada, suspensão e retorno; nenhuma lacuna apresentada como medição contínua. |
| M06 | P1 | Parcial. Replay cobre ruído de posição, velocidade indisponível, amostras rejeitadas, perda de sinal e séries. Falta medir a resposta do parcial a mudanças de velocidade contra uma referência. | Cobrir jitter, aceleração, pontos inválidos, timestamps, perda/reaquisição, pausa e várias séries; conferir distância e ritmo contra referência. |
| M07 | P1 | Parcial. Há regressões de escrita, reparação, linha truncada, segmentos TCX, BPM e controlos de treino. Faltam reconexão BLE e fluxos completos com serviços nativos. | Testes de falha de escrita, recuperação, reconexão, XML e fluxos completos aprovados. |
| M08 | P1 | Validar precisão e autonomia em água. | Relatório em vários dispositivos/montagens, com referência, erro, latência, consumo e critérios previamente definidos. |
| M09 | P1 | Expiração de cinco segundos implementada. Teste cobre renovação, pacote inválido, leitura antes do callback e expiração. Falta ensaio com banda física. | Sem novas medições após prazo definido, UI indica indisponibilidade e pontos não reutilizam BPM antigo. |
| M10 | P1 | Parcial. Um TCX de treino livre gerado em Android passou os XSD da Garmin. Testes verificam segmentos, totais e limites de BPM/cadência. Falta importar os cenários completos num serviço externo. | Ficheiros com pausas, segmentos, várias séries e HR importados corretamente; tempos/distâncias conferidos. |
| M11 | P1 | Dar controlo e informação sobre dados locais. | Informação de privacidade acessível, explicação das permissões, eliminação de sessões e teste do resultado; requisitos de distribuição revistos antes da publicação. |
| M12 | P1 | Validar iOS e Android release. | Instalação real, permissões, sensores, partilha e ciclo de vida testados por plataforma; configuração iOS de segundo plano alinhada com o comportamento prometido. |
| M13 | P1 | Correção testada com falha de escrita real. O aviso mantém-se na sessão e a pausa ou exportação tenta reparar o diário com os pontos em memória. Se o processo morrer durante a falha, esses pontos podem perder-se. | Falha visível até resolução, estratégia de repetição explícita e teste sem perda silenciosa; flush não apresentado como confirmação de todas as escritas. |
| M14 | P1 | Guardar metadados de sessão independentemente de GPS. | Treino sem fix mantém duração, modo/configuração e dados disponíveis; interrupção recupera contexto suficiente para apresentar a sessão. |
| M15 | P2 | Extrair controlador comum de sessão dos três widgets. | Transições e temporização centralizadas, mantendo comportamento coberto por testes. |
| M16 | P2 | Uniformizar marca e idioma; coexistem Remo, VOGA, Rowing tracker e textos PT/EN. | Nome, textos e recursos coerentes em ecrãs, sistema e materiais de distribuição. |
| M17 | P2 | Verificar acessibilidade e ergonomia na água. | Testes de ecrãs pequenos, escala de texto, contraste solar, alvos de toque, orientação e toques acidentais; instruções claras de montagem/calibração. |
| M18 | P2 | Concluído em 2026-11-16. | Corrigir curly_braces_in_flow_control_structures em exp_gps.dart e obter flutter analyze limpo. |
| M19 | P2 | Automatizar verificações e manter documentação sincronizada. | Pipeline com análise/testes, versão rastreável e atualização de resultados sem alegações históricas incorretas. |
| M20 | P2 | Preparar suporte e diagnóstico. | Canal de contacto, reprodução de incidentes e diagnóstico local/exportável sem exposição desnecessária de trajetos. |
| M21 | P1 | Rever dependências, licenças e materiais de distribuição. | Inventário e permissões revistos, licença do projeto definida e checklist de distribuição validada para as plataformas escolhidas. |
| M22 | P1 | Validar utilidade comercial com utilizadores. | Piloto com remadores documenta fiabilidade, facilidade de uso, problemas e intenção de utilização/pagamento; definir público e proposta de valor. |

## Condições de passagem

**Piloto fechado:** recuperar/exportar sessões interrompidas, corrigir temporizadores, instalar uma versão testada e comunicar limitações conhecidas aos participantes.

**Lançamento público:** fechar P0 e itens P1 relevantes para a promessa do produto; documentar qualquer limitação deliberada e a sua validação. Obter testes automatizados aprovados, análise estática limpa, evidência física e builds de produção verificados. Um APK debug ou testes sintéticos isolados não satisfazem este critério.

## Como atualizar

Para encerrar um item, registar data, alteração e evidência concreta (teste, relatório ou artefacto). Manter falhas conhecidas visíveis. Não atribuir percentagem de prontidão sem critérios mensuráveis.


## Validação da fase 0 — 2026-11-16

M18 concluído em 16 de novembro. Após a correção das chavetas em `processPosition`, a análise terminou sem problemas e os 33 testes passaram.

O autor registou a execução num Samsung Galaxy S22 em [humano.md](humano.md). Ficaram por registar as horas e por executar os ensaios em água, o build de produção e a validação iOS. O diagnóstico do ambiente indicava licenças Android pendentes e componentes de compilação Windows em falta.

## Seguimento do ensaio de 2026-11-22

- Comparar a cadência na retoma e na recuperação com vídeo ou contagem simultânea, incluindo o padrão de pico observado aos 30:14 ativos. Reproduzir antes de ajustar o detector.
- Distinguir tempo decorrido, de cronómetro e em movimento na análise da sessão. Guardar a causa das interrupções quando conhecida e permitir identificar as séries no TCX. Verificar com duas séries, pausas e uma falha GPS controlada.
- Priorizar a sobrecontagem reportada no arranque e no final. Comparar séries com e sem zona da ponte e usar a qualidade do sinal e a coerência velocidade/deslocamento para avaliar anomalias GPS também em água aberta. Validar a apresentação dos tempos de remo por importação externa antes de alterar o TCX.
- Verificar no barco o atraso da primeira indicação de voga, a sobrecontagem sustentada a 20 rem/min e o parcial perante quedas isoladas de velocidade. Os testes sintéticos do arranque e do filtro de apresentação passaram em 22 de novembro.
- No próximo ensaio, ativar o diagnóstico antes do arranque, identificar um minuto a 20 rem/min e guardar o JSONL e a referência temporal do relógio ou da contagem manual. Comparar disparos e parcial perto das pontes, medir autonomia e verificar a partilha no telemóvel.
