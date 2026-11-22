# Guia de trabalho humano — Remo / VOGA

Atualizado em 2026-11-18 para a versão `1.0.0+1`. Usa este guia para escolher a próxima entrega e registar o que verificaste. Os critérios por item estão no [backlog](MELHORIAS.md). Consulta também as [instruções do repositório](AGENTS.md) e a [constituição](CONSTITUTION.md).

**A fase 0 está concluída.** Na revisão de 18 de novembro, a análise estática terminou sem diagnósticos e passaram 46 testes. Num Pixel 3a emulado com Android 14 e permissões já concedidas, foi possível iniciar e pausar nos três modos. Um treino livre com GPS simulado abriu o seletor de partilha e gerou um TCX válido pelos esquemas da Garmin. O ensaio anterior no Samsung Galaxy S22 foi reportado pelo autor. Os ensaios em água e com banda física, a importação externa e as versões de produção continuam pendentes. [Revisão técnica](REVISAO.md) · [Registo de validação](validação.md)

**Próxima entrega para recuperar um treino.** Define na fase 1 quais os tempos que devem sobreviver ao fecho da aplicação. Na fase 2, guarda o início, o modo e a duração mesmo quando não há posição GPS. Na fase 3, demonstra que consegues encerrar o processo, reabrir a app, encontrar o treino e reexportar os pontos guardados.

## Como interpretar as horas

As horas da tabela são as estimativas originais para as fases completas. O esforço restante precisa de nova estimativa à medida que registares horas reais. Os valores incluem implementação, testes próprios e documentação por uma pessoa com experiência intermédia em Flutter/Dart e familiaridade com a aplicação. Excluem o tempo de revisão, esperas de aprovação das lojas, deslocações, compra de equipamentos e correções maiores descobertas no piloto.

Se ainda estiveres a aprender Flutter, reserva aproximadamente 1,5 a 2 vezes estas horas. São estimativas de planeamento, não compromissos. Regista o tempo real e recalcula depois das primeiras três fases.

| Fase | Trabalho | IDs | Horas |
|---|---|---|---|
| 0 | Preparação e análise estática | M18 | 2–4 |
| 1 | Regras e controlador de sessão | M03, M15 | 12–20 |
| 2 | Persistência e falhas de escrita | M13, M14, parte M07 | 12–20 |
| 3 | Histórico, recuperação e eliminação | M01, parte M11 | 10–16 |
| 4 | Temporizadores e segundo plano | M04, M05 | 10–18 |
| 5 | GPS e testes de métricas | M06 | 8–14 |
| 6 | Bluetooth e frescura do BPM | M09, parte M07 | 6–10 |
| 7 | Exportação e importação TCX | M10, parte M07 | 6–10 |
| 8 | Testes completos, automação e documentação | M07 restante, M19 | 8–14 |
| 9 | Marca, ergonomia e acessibilidade | M16, M17 | 8–14 |
| 10 | Privacidade, suporte e licenças | M11 restante, M20, M21 | 8–14 |
| 11 | Configuração e validação de produção | M02, M12 | 10–18 |
| 12 | Ensaios na água e bateria | M08 | 12–20 |
| 13 | Piloto e decisão comercial | M22 | 8–14 |
| **Total base** | **Todas as fases** | **M01–M22** | **120–206 h** |

Reserva mais 20–30% para correções após revisão e ensaios: **aproximadamente 144–268 horas no total**. A 10 horas por semana são cerca de 15–27 semanas; a 20 horas por semana, 8–14 semanas, sem contar esperas externas. A cobertura de testes está repartida pelas fases: não somes novamente M07 por inteiro.

## Como trabalhar comigo

1. Faz uma fase de cada vez. As fases 9 e 10 podem ser adiantadas, mas mantém a revisão por entregas.
2. Antes de editar, consulta as alterações locais existentes e preserva o trabalho que já está feito. Guarda uma cópia ou ponto de recuperação identificado.
3. Implementa o comportamento e os testes da fase.
4. Executa a análise estática e os testes. Regista resultados reais, mesmo quando falham.
5. Atualiza os itens correspondentes no backlog com evidência; usa “implementado, aguarda revisão” até eu rever.
6. Envia a mensagem-modelo no fim deste ficheiro. Não precisas de esperar por toda a aplicação para pedir revisão.
7. Corrige os problemas identificados e pede nova revisão do que mudou.

Não coloques palavras-passe, chaves de assinatura ou ficheiros de credenciais nas entregas.

## Fase 0 — Preparar o trabalho (2–4 h)

- [x] Registar a versão do ambiente e os resultados iniciais de análise e testes.
- [x] Abrir a aplicação em Android físico. O autor reportou o ensaio no Samsung Galaxy S22, ainda em terra.
- [x] Corrigir o diagnóstico de chavetas em `processPosition` e repetir a análise e os testes. Em 16 de novembro, passaram os 33 testes existentes e a análise ficou limpa.
- [x] Criar o [registo de validação](validação.md). As horas reais continuam por preencher.

<details>
<summary>Saída inicial dos comandos, anterior à correção das chavetas</summary>

```text
flutter --version
Flutter 3.35.1 • channel stable •
https://github.com/flutter/flutter.git
Framework • revision 20f8274939 (1 year, 3 months
ago) • 2025-08-14 10:53:09 -0700
Engine • hash
6cd51c08a88e7bbe848a762c20ad3ecb8b063c0e (revision
1e9a811bf8) (14 months ago) • 2025-08-13
23:35:25.000Z
Tools • Dart 3.9.0 • DevTools 2.48.0
PS C:\Users\squar\remo> flutter doctor -v
[√] Flutter (Channel stable, 3.35.1, on Microsoft
    Windows [Version 10.0.26200.9974], locale pt-PT)
    [935ms]
    • Flutter version 3.35.1 on channel stable at
      C:\src\flutter\flutter
    • Upstream repository
      https://github.com/flutter/flutter.git
    • Framework revision 20f8274939 (1 year, 3
      months ago), 2025-08-14 10:53:09 -0700
    • Engine revision 1e9a811bf8
    • Dart version 3.9.0
    • DevTools version 2.48.0
    • Feature flags: enable-web,
      enable-linux-desktop, enable-macos-desktop,
      enable-windows-desktop, enable-android,
      enable-ios, cli-animations,
      enable-lldb-debugging

[√] Windows Version (Windows 11 or higher, 25H2,
    2009) [1 685ms]

[!] Android toolchain - develop for Android devices
    (Android SDK version 36.0.0) [4,1s]
    • Android SDK at
      C:\Users\squar\AppData\Local\Android\sdk
    • Emulator version 36.1.9.0 (build_id 13823996)
      (CL:N/A)
    • Platform android-36.1, build-tools 36.0.0
    • Java binary at: C:\Program
      Files\Android\Android Studio\jbr\bin\java
      This is the JDK bundled with the latest
      Android Studio installation on this machine.
      To manually set the JDK path, use: `flutter
      config --jdk-dir="path/to/jdk"`.
    • Java version OpenJDK Runtime Environment
      (build 21.0.10+-14961533-b1163.108)
    ! Some Android licenses not accepted. To resolve
      this, run: flutter doctor --android-licenses

[√] Chrome - develop for the web [526ms]
    • Chrome at C:\Program
      Files\Google\Chrome\Application\chrome.exe

[!] Visual Studio - develop Windows apps (Visual
    Studio Build Tools 2022 17.14.45) [524ms]
    • Visual Studio at C:\Program Files
      (x86)\Microsoft Visual Studio\2022\BuildTools
    • Visual Studio Build Tools 2022 version
      17.14.37906.3
    • Windows 10 SDK version 10.0.22621.0
    X Visual Studio is missing necessary components.
      Please re-run the Visual Studio installer for
      the "Desktop development with C++" workload,
      and include these components:
        MSVC v142 - VS 2019 C++ x64/x86 build tools
         - If there are multiple build tool versions
         available, install the latest
        C++ CMake tools for Windows
        Windows 10 SDK

[√] Android Studio (version 2026.1.2) [19ms]
    • Android Studio at C:\Program
      Files\Android\Android Studio
    • Flutter plugin can be installed from:
      
      https://plugins.jetbrains.com/plugin/9212-flut
      ter
    • Dart plugin can be installed from:
      
      https://plugins.jetbrains.com/plugin/6351-dart
    • Java version OpenJDK Runtime Environment
      (build 21.0.10+-14961533-b1163.108)

[√] IntelliJ IDEA Ultimate Edition (version 2024.2)
    [16ms]
    • IntelliJ at C:\Program
      Files\JetBrains\IntelliJ IDEA 2024.2.3
    • Flutter plugin can be installed from:
      
      https://plugins.jetbrains.com/plugin/9212-flut
      ter
    • Dart plugin can be installed from:
      
      https://plugins.jetbrains.com/plugin/6351-dart

[√] VS Code (version unknown) [15ms]
    • VS Code at
      C:\Users\squar\AppData\Local\Programs\Microsof
      t VS Code
    • Flutter extension version 3.146.0
    X Unable to determine VS Code version.

[√] Connected device (3 available) [370ms]
    • Windows (desktop) • windows • windows-x64    •
      Microsoft Windows [Version 10.0.26200.9974]
    • Chrome (web)      • chrome  • web-javascript •
      Google Chrome 157.0.8103.51
    • Edge (web)        • edge    • web-javascript •
      Microsoft Edge 157.0.4341.60

[√] Network resources [884ms]
    • All expected network resources are available.

! Doctor found issues in 2 categories.
flutter analyze
Analyzing remo...                    

   info - Statements in an if should be enclosed in
          a block - lib\exp_gps.dart:77:108 -
          curly_braces_in_flow_control_structures

1 issue found. (ran in 91.7s)
 flutter test
00:04 +33: All tests passed! 
```

</details>

## Fase 1 — Definir e centralizar a sessão (12–20 h)

Ficheiros principais: `lib/just_row.dart`, `lib/segunda_pagina.dart`, `lib/pagina_metros.dart` e `lib/exp_gps.dart`.

- [ ] Escreve primeiro as definições de tempo decorrido, tempo ativo, tempo de trabalho e descanso.
- [ ] Decide explicitamente o efeito de pausa manual, paragem do barco e perda de GPS. Perda de sinal não prova que o barco parou.
- [ ] Desenha uma tabela de transições: preparado, contagem inicial, trabalho, descanso, pausa e terminado.
- [ ] Cria um controlador comum, por exemplo `lib/controllers/workout_session_controller.dart`, com relógio substituível nos testes.
- [ ] Faz os ecrãs consumirem o estado do controlador e enviarem ações. Migra um modo de cada vez.
- [x] No modo por distância, iniciar uma nova série preserva os pontos e a distância da sessão. O resumo apresenta o total de todas as séries.
- [ ] Alinha as métricas do ecrã, do resumo e do TCX nos três modos.
- [ ] Testa iniciar, pausar, retomar, terminar e reiniciar nos três modos.

**Aceitação:** tempo e estado têm uma fonte comum; a interface não diz “pausa automática” enquanto executa outra regra. A distinção entre métricas está documentada.

**Entrega:** tabela de transições, alterações do controlador e testes. Pede revisão antes de construir recuperação sobre este modelo.

## Fase 2 — Guardar sessões e lidar com falhas (12–20 h)

Ficheiros: `lib/services/workout_store.dart`, `lib/models/training_point.dart`, controlador de sessão e GPS.

- [ ] Define metadados com identificador, versão do formato, início, modo, configuração, estado e totais necessários à recuperação.
- [ ] Guarda a existência da sessão mesmo sem GPS. Define quais dados de cadência/HR precisas de conservar independentemente dos pontos GPS.
- [x] Gravar os pontos GPS aceites num diário JSONL incremental.
- [x] Manter o aviso de falha de escrita quando chega outra posição GPS. O `flush` comunica o erro pendente.
- [x] Tentar reparar o diário na pausa ou na exportação. A reparação escreve um ficheiro temporário a partir dos pontos em memória e substitui o diário após concluir a escrita.
- [x] Testar uma escrita falhada, a reparação sem pontos duplicados e a leitura dos pontos anteriores a uma última linha truncada. [Testes de GPS e persistência](test/gps_journal_test.dart)
- [ ] Define como gravar os metadados sem escritas parciais e limitar a memória ocupada pelos pontos pendentes.
- [ ] Testa o reinício do processo e uma sessão sem GPS. Se o processo terminar antes de reparar uma falha, podem perder-se os pontos que só estavam em memória.

**Aceitação:** os dados confirmados sobrevivem ao reinício e as perdas/falhas não são silenciosas.

**Entrega:** formato de dados, estratégia de falha e testes com erros simulados.

## Fase 3 — Histórico, recuperação e eliminação (10–16 h)

- [ ] Acrescenta acesso ao histórico no ecrã inicial.
- [ ] Liga a listagem a `WorkoutStore.list()` ou à API revista na fase 2.
- [ ] Mostra data, duração, distância e indicação de sessão interrompida.
- [ ] Cria detalhe de treino e exportação a partir dos dados guardados, sem depender de `sessaoAtual`.
- [ ] Ao abrir a app, identifica sessões incompletas. Permite recuperar os dados e finalizar; se permitires retomar, cria um novo segmento sem inventar percurso ou tempo.
- [ ] Implementa eliminação com confirmação e atualiza a lista após sucesso.
- [ ] Trata lista vazia, ficheiro ilegível, erro de leitura e erro de eliminação.
- [ ] Testa gravar, fechar o processo, abrir, consultar, exportar e eliminar.

**Aceitação:** um utilizador recupera o treino sem aceder manualmente ao sistema de ficheiros.

**Entrega:** fluxo completo demonstrado e testes; inclui uma sessão interrompida e uma sem pontos GPS.

## Fase 4 — Temporizadores e ciclo de vida (10–18 h)

- [x] Medir o descanso por distância pelo tempo transcorrido. A pausa manual congela a contagem e o primeiro callback após o prazo inicia a série seguinte. Há testes de pausa e retoma do descanso. [Testes dos ecrãs de treino](test/training_screens_test.dart)
- [ ] Usa tempo monotónico para medir intervalos durante o processo; define separadamente como recuperar após reinício e lidar com mudanças do relógio civil.
- [ ] Faz os timers apenas atualizar o ecrã ou verificar transições; o número de callbacks não deve definir o tempo.
- [ ] Decide o comportamento quando a app volta depois de perder uma ou várias transições de fase.
- [ ] Implementa uma política explícita para segundo plano: continuidade onde validada ou interrupção/pausa claramente representada.
- [ ] Alinha configuração de plataforma e mensagens com essa política.
- [ ] Testa chamada, bloqueio, mudança de app, regresso, saída de rota e morte do processo.
- [ ] Verifica que não ficam timers ou subscrições duplicados.

**Aceitação:** um callback atrasado não prolonga descanso nem fabrica medições. Android e iOS têm comportamento documentado, mesmo que diferente.

**Entrega:** tabela de cenários e resultados por plataforma. O que não conseguires testar deve ficar marcado como pendente.

## Fase 5 — GPS e métricas (8–14 h)

- [x] Reproduzir posições em `processPosition` com relógio controlado. Há casos de jitter em repouso, velocidade indisponível, precisão fraca, salto de posição, timestamp repetido e entrega atrasada.
- [x] Verificar que os pontos rejeitados preservam a referência e que a recuperação após perda de sinal inicia um segmento sem acrescentar distância à lacuna.
- [x] Conferir distâncias de série e sessão e segmentos TCX após pausa e nova série. [Testes de GPS e persistência](test/gps_journal_test.dart)
- [ ] Acrescenta casos de aceleração, mudança de ritmo e chegada de uma posição anterior à última aceite.
- [ ] Confere tempos, unidades, ritmo médio e distância com resultados esperados calculados independentemente.
- [ ] Guarda pequenos exemplos de trajetos reais anonimizados para replay, quando disponíveis.

**Aceitação:** os testes verificam resultados observáveis; não são apenas uma cópia das fórmulas da implementação.

**Entrega:** casos de teste, resultados esperados e limitações que continuam a exigir água.

## Fase 6 — Bluetooth e BPM atual (6–10 h)

- [x] Registar a chegada da última medição válida e expirar o BPM após cinco segundos. O mostrador assinala a indisponibilidade e os novos pontos GPS deixam de reutilizar o valor antigo.
- [x] Testar notificações de 8 e 16 bits, pacote incompleto, renovação do prazo e leitura após silêncio. [Teste de frequência cardíaca](test/heart_rate_controller_test.dart)
- [ ] Confirma se o prazo de cinco segundos é adequado à banda que usas e regista o modelo.
- [ ] Testa perda de ligação, reconexão, descoberta de características, novas notificações e cancelamento ao sair.
- [ ] Experimenta desligar a banda e Bluetooth durante uma sessão real.

**Entrega:** testes, prazo escolhido e registo dos modelos de banda testados.

## Fase 7 — TCX (6–10 h)

- [ ] Gera exemplos com sessão simples, pausas, várias séries, HR indisponível e sessão recuperada.
- [ ] Confere timestamps UTC, distância acumulada monotónica e tempo total segundo as regras da fase 1.
- [x] Validar o TCX de um treino livre com GPS simulado pelos esquemas Garmin Training Center Database v2 e Activity Extension v2. Os testes também verificam os limites de BPM e cadência que o XML admite.
- [ ] Repete a validação de esquema para os exemplos com pausas, várias séries e sessão recuperada.
- [ ] Importa exemplos nos serviços que pretendes anunciar como compatíveis.
- [ ] Compara os valores importados com o treino de origem.
- [x] Abrir o seletor de partilha no Android 14 emulado a partir do treino livre.
- [ ] Testa cancelamento, exportação sem pontos e partilha nos dispositivos físicos suportados.

**Aceitação:** não basta gerar XML válido; os exemplos importados representam corretamente a sessão.

**Entrega:** ficheiros de exemplo sem trajetos pessoais, resultados de validação e serviços efetivamente testados.

## Fase 8 — Regressão e automação (8–14 h)

- [ ] Acrescenta testes de widgets/integração para iniciar, pausar, terminar, voltar, recuperar e exportar.
- [ ] Inclui permissões negadas, sensores sem dados e várias séries.
- [ ] Configura uma pipeline com SDK definido, obtenção de dependências, análise estática e testes.
- [x] Exercitar GPS, validade de BPM e ecrãs com entradas controladas. Os testes de widget cobrem o pedido de arranque cancelado por «Reset» nos três modos e transições nas séries por tempo e distância.
- [x] Registar versão, comandos, resultados e limites da validação de 18 de novembro no [README](README.md) e na [revisão técnica](REVISAO.md).

**Entrega:** pipeline executada e evidência de regressão dos três modos. Os testes das fases anteriores entram aqui sem terem de ser reescritos.

## Fase 9 — Marca e utilização na água (8–14 h)

- [ ] Escolhe o nome final e idioma inicial.
- [ ] Uniformiza título, ecrã inicial, textos de sistema, exportação, ícones e splash.
- [ ] Acrescenta instruções curtas para montagem fixa, calibração e interpretação de sinal indisponível.
- [ ] Testa ecrã pequeno, horizontal/vertical e texto ampliado.
- [ ] Verifica contraste ao sol, legibilidade à distância de montagem e tamanho dos controlos.
- [ ] Reduz o risco de terminar/apagar um treino por toque acidental, sem tornar os controlos difíceis.
- [ ] Verifica rótulos de acessibilidade e ordem de navegação.

**Entrega:** capturas das variantes, dispositivos/tamanhos e problemas encontrados. Validação visual no computador não substitui legibilidade no barco.

## Fase 10 — Dados, suporte e distribuição (8–14 h)

- [ ] Faz inventário dos dados guardados, ficheiros temporários, permissões, dependências e eventuais comunicações.
- [ ] Escreve informação de privacidade fiel ao comportamento implementado e torna-a acessível na app.
- [ ] Verifica eliminação de dados e define tratamento dos ficheiros temporários de exportação.
- [ ] Explica localização, Bluetooth e notificações no momento em que fazem sentido.
- [ ] Define contacto de suporte e modelo de reporte: versão, dispositivo, passos, resultado esperado/obtido.
- [ ] Se criares diagnóstico exportável, remove trajetos e outros dados pessoais por defeito.
- [ ] Revê licenças de código, dependências, imagens e fontes; define a licença do projeto.
- [ ] Consulta os requisitos oficiais vigentes das lojas escolhidas e prepara descrições, capturas e declarações correspondentes.

**Entrega:** inventário, textos, recursos/licenças e checklist de distribuição. A revisão de código não substitui validação jurídica quando esta for necessária.

## Fase 11 — Produção Android/iOS (10–18 h)

Pré-requisitos: Android físico; para compilar e validar iOS, acesso a macOS/Xcode e dispositivo iOS. Contas de distribuição só são necessárias para as etapas que as exigem.

- [ ] Define identificadores finais antes de criar a distribuição.
- [ ] Configura assinatura Android de produção e armazenamento seguro da chave e recuperação; retira a assinatura debug do fluxo release.
- [ ] Configura identidade, assinatura e capacidades iOS de acordo com o comportamento suportado.
- [ ] Confere permissões e remove as que não sejam necessárias.
- [ ] Gera artefactos de produção para as plataformas escolhidas usando a documentação atual.
- [ ] Instala e testa instalação limpa, atualização, permissões, sensores, partilha e armazenamento.
- [ ] Confirma que atualizar preserva os treinos e que o histórico funciona na versão release.
- [ ] Regista a versão exata e os dispositivos. Entrega para revisão antes de distribuição pública.

**Entrega:** resultados e identificação dos artefactos, sem chaves ou credenciais. Se começares apenas por Android, marca iOS como fora do primeiro lançamento e recalcula esforço; não o marques como validado.

## Fase 12 — Ensaios na água (12–20 h)

- [ ] Define antes dos ensaios os limites aceitáveis de erro de cadência, distância, atraso de ritmo e consumo por hora.
- [ ] Escolhe referência independente, montagem e percurso; regista dispositivo, sistema e condições.
- [ ] Testa cadências constantes de 20, 24, 30 e 36 SPM e os extremos suportados quando praticável.
- [ ] Testa arranque, mudança de ritmo, paragem superior a seis segundos e retoma.
- [ ] Repete com ondulação e montagens representativas.
- [ ] Executa séries por tempo/distância e sessões longas para bateria, aquecimento e estabilidade.
- [ ] Compara medidas com referência, registando erro médio, piores casos e atraso; não escondas falhas na média.
- [ ] Repete os casos que falharam depois das correções.

**Entrega:** relatório com dados e conclusão por critério. Estas horas cobrem execução/análise; correções inesperadas usam a margem do plano.

## Fase 13 — Piloto e decisão de lançamento (8–14 h)

- [ ] Recruta um pequeno grupo de remadores do público pretendido, por exemplo 5–10.
- [ ] Distribui uma versão identificada com limitações e instruções claras.
- [ ] Pede sessões nos modos relevantes e recolhe incidentes, dificuldades e treinos recuperados/perdidos.
- [ ] Pergunta o que usam atualmente, em que a app ajuda e se a usariam regularmente ou pagariam por ela.
- [ ] Agrupa problemas por impacto; corrige primeiro perda de dados, medições incorretas e bloqueios.
- [ ] Atualiza M01–M22 com evidências e limitações deliberadas.
- [ ] Pede revisão final antes de decidir publicar.

**Aceitação:** P0 resolvidos, P1 relevantes fechados ou explicitamente limitados, critérios físicos cumpridos e builds de produção verificados. A duração de calendário depende da disponibilidade dos participantes e pode exceder as horas ativas estimadas.

## Mensagem para pedir revisão de uma fase

Copia e preenche:

> Terminei a fase [número] do humano.md.
> Itens: [Mxx].
> Comportamento implementado: [descrição curta].
> Ficheiros alterados: [lista].
> Testes/comandos executados e resultados: [resultados reais].
> Dispositivos e cenários testados: [lista ou não testado].
> Limitações/falhas conhecidas: [lista].
> Decisões que precisam de atenção: [lista].
> Revê correção, regressões, casos de falha e critérios de aceitação.
> Primeiro apresenta os problemas encontrados; não alteres o código nesta revisão.

A revisão pode identificar correções e novos testes necessários. Uma fase revista não certifica automaticamente toda a aplicação nem substitui os ensaios físicos.

## Registo pessoal

| Fase | Início | Horas reais | Implementada | Revista | Evidência / pendências |
|---|---|---|---|---|---|
| 0 | | | Sim | 16/11 | M18 fechado. Horas por registar. |
| 1 | | | Parcial | Parcial, 18/11 | Totais por distância e arranque pendente corrigidos. Falta o controlador comum. |
| 2 | | | Parcial | Parcial, 18/11 | Reparação do diário testada. Faltam metadados e sessão sem GPS. |
| 3 | | | [ ] | [ ] | Falta o histórico para consultar, reexportar e eliminar treinos na app. |
| 4 | | | Parcial | Parcial, 18/11 | Descanso por distância corrigido. Falta verificar suspensão no telemóvel. |
| 5 | | | Parcial | Parcial, 18/11 | GPS testado por replay. Falta medir a resposta do parcial contra uma referência. |
| 6 | | | Parcial | Parcial, 18/11 | Validade do BPM testada. Falta ensaio de reconexão com banda. |
| 7 | | | Parcial | Parcial, 18/11 | TCX de treino livre validado. Falta importar e conferir os valores num serviço externo. |
| 8 | | | Parcial | Parcial, 18/11 | Há regressões de widget e armazenamento. Faltam a pipeline e os fluxos completos. |
| 9 | | | [ ] | [ ] | |
| 10 | | | [ ] | [ ] | |
| 11 | | | [ ] | [ ] | |
| 12 | | | [ ] | [ ] | |
| 13 | | | [ ] | [ ] | |

## Percurso curto para usar a aplicação no barco

Para um side project, eu não seguiria o plano inteiro. O plano anterior estava dimensionado para lançar um produto comercial. Para aprender e construir algo que uses no barco, concentra-te em fiabilidade, sensores e testes. São também as partes mais interessantes deste projeto.

Não sei qual é a área do teu mestrado; esta prioridade assume que queres aprender engenharia de software e desenvolver uma aplicação útil.

| Trabalho | Vale o teu tempo? | O que aprendes |
|---|---|---|
| Testar GPS com dados simulados — fase 5 | Muito | Séries temporais, ruído, casos extremos e testes determinísticos. |
| Guardar e recuperar treinos — fases 2 e 3 | Muito | Persistência, formatos de dados e recuperação após falhas. |
| Temporizadores e estados — fases 1 e 4 | Muito, com âmbito reduzido | Máquinas de estados, concorrência e diferença entre tempo real e callbacks. |
| Ensaios na água — fase 12 | Muito | Desenho experimental, comparação com referência e diferença entre teoria e prática. |
| Bluetooth — fase 6 | Sim, se usares banda | Protocolos, eventos assíncronos, reconexão e validade dos dados. |
| Exportação TCX — fase 7 | Sim, versão mínima | Interoperabilidade e validação de formatos. |
| Automação — fase 8 | Sim, pequena | Uma pipeline simples de análise e testes é aprendizagem útil. |
| Marca, suporte, lojas e piloto comercial | Adia | Fazem sentido quando quiseres distribuir ou vender, mas acrescentam pouco ao núcleo técnico agora. |

O percurso curto partiu das estimativas abaixo. A base técnica já está estabelecida e há trabalho aproveitável nos passos 3 a 5.

1. Estabelecer uma base — concluído.
   A fase 0 fechou o aviso de análise. O registo do S22 e a revisão de 18 de novembro identificam os ambientes em que a aplicação foi experimentada.
2. Fazer um ensaio curto na água — 2–4 h.
   Compara cadência com contagem manual e observa GPS, legibilidade e falhas. Faz isto cedo: vais descobrir quais problemas merecem realmente código.
3. Completar os testes de GPS — estimativa inicial de 6–10 h.
   Parte dos casos de repouso, salto, perda de sinal e retoma já cobertos. Acrescenta uma aceleração conhecida e mede quanto tempo o parcial demora a acompanhar a mudança.
4. Não perder treinos — 8–14 h.
   Aproveita o diário de pontos e a reparação já testados. Guarda a duração e o modo mesmo sem GPS. Liga o histórico à reexportação e testa fechar o processo a meio.
5. Corrigir tempo e pausas — 6–10 h.
   Usa os testes do descanso por distância como regressão. Define os estados partilhados e confere o tempo no ecrã, no resumo e no TCX após uma pausa.
6. Validar o resultado — 4–8 h.
   Repete o ensaio, importa um TCX e configura uma pipeline simples. Regista o que melhorou e o que continua errado.

O percurso completo tinha uma estimativa inicial de 28–49 horas. Para estimar o que falta, regista as horas reais das próximas entregas.

O que eu deixaria de fora por agora:

- iOS, se só usas Android.
- Funcionamento contínuo em segundo plano: começa por suportar treino com a app aberta e representar corretamente interrupções.
- Publicação nas lojas, monetização e estudos de intenção de pagamento.
- Uniformização completa da marca, múltiplos idiomas e material promocional.
- Testes em muitos modelos de telemóvel: começa pelo teu.
- Arquitetura extensível para possibilidades futuras e cobertura de testes por atingir uma percentagem.

Mantém, contudo, o básico: não guardar segredos no repositório, permitir apagar os teus treinos e não apresentar dados antigos como atuais.

Para um projeto de mestrado ou portefólio, “medi o erro, reproduzi uma falha e demonstrei a correção” tem mais valor técnico do que “publiquei uma app com muitos ecrãs”. O melhor objetivo neste momento seria: conseguir fazer um treino completo, confiar nas métricas dentro de limites conhecidos e recuperar os dados se a aplicação fechar.
