# Remo / VOGA

Aplicação Flutter para acompanhar treinos de remo com GPS, cadência e frequência cardíaca BLE. A interface apresenta a marca VOGA; a uniformização do nome está pendente.

## Estado — 2026-11-18

MVP em desenvolvimento, candidato a piloto controlado após corrigir recuperação de treinos e temporizadores. Ainda não validado para lançamento comercial. A precisão na água, autonomia e continuidade em segundo plano exigem testes físicos.

## Funcionalidades implementadas

- Treino livre, séries por tempo e séries por distância.
- Deteção de remadas com aceleração horizontal assinada, calibração e filtros temporais.
- GPS com rejeição de precisão superior a 15 m, filtragem de velocidade, deteção de perda de sinal e métricas de distância/ritmo.
- Ligação a bandas cardíacas BLE e tentativas de reconexão.
- Exportação TCX da sessão em memória.
- Gravação incremental local dos pontos GPS em JSONL.
- Controlo em modo horizontal e prevenção de suspensão do ecrã.

A captura e o processamento são locais. A gravação incremental ainda não tem histórico, recuperação ou eliminação acessíveis pela interface. Não confundir persistência no disco com recuperação completa de uma sessão.

## Desenvolvimento

Requer Flutter e os SDK das plataformas pretendidas. Usar dispositivo físico para validar sensores.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Na revisão de 2026-11-18 passaram 46 testes e a análise estática terminou sem diagnósticos. Os três modos iniciaram e pausaram num emulador Android 14. A validação em água, a assinatura de produção e os ensaios iOS continuam pendentes.

## Documentação

- [AGENTS.md](AGENTS.md): instruções para Codex e outros agentes, arquitetura e memória técnica.
- [CONSTITUTION.md](CONSTITUTION.md): princípios e invariantes.
- [REVISAO.md](REVISAO.md): evidências, limitações e resultados de validação.
- [MELHORIAS.md](MELHORIAS.md): prioridades, critérios de conclusão e condições de lançamento.

A configuração Android ainda utiliza assinatura debug e identificador de exemplo. A configuração comercial e as licenças aplicáveis devem ser revistas antes da distribuição.
