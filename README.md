# TaskTasker

Aplicativo pessoal Android de produtividade e organização diária desenvolvido em **Flutter / Dart**, com **Riverpod**, **Isar**, funcionamento **100% offline**, alarmes exatos/notificações locais, árvore de tarefas (`TaskTree`), Radar de prioridades, backup completo portátil (`.ZIP` com anexos e SHA-256), 12 temas **WCAG AA** e o mascote interativo em pixel art **Sapinho `V00-B`**.

## Principais Funcionalidades

- **Rotinas Diárias e Ciclo de Vida:** divisões personalizáveis (*Manhã*, *Tarde*, *Noite*, *Para Amanhã*), propagação de tarefas pendentes sem reescrever snapshots históricos, revisão diária rápida e Inbox permanente.
- **Prioridades e Cores:**
  - **Branca (Padrão):** tarefas do dia.
  - **Azul (Hábitos Recorrentes):** catálogo mestre `BlueHabit` com cadências diárias, dias alternados, semanais ou personalizadas.
  - **Amarela (Importante/Frequente):** acompanha até conclusão ou revisão.
  - **Vermelha (Crítica com Data):** aviso das 8h + alarme individual opcional com preservação de data futura.
- **Fim de Semana e TaskTree:** backlog dedicado para sábado/domingo com sincronização parcial de subtarefas/mini-tarefas e mutações centralizadas via `TaskTreeDelegate`.
- **Alarmes e Notificações:** `ActionBroadcastReceiver` registrado, IDs seguros `< 2^31 - 1` (`id * 16`), reconciliador cross-isolate (`RandomAccessFile.lock`), fallback honesto para alarmes inexatos, horário de silêncio e privacidade dinâmica de tela de bloqueio.
- **Ponte Local ChatGPT Plus ↔ Google Agenda (`Schema v6`):** importação automática somente-leitura (`READ_CALENDAR`, sem OAuth e sem `INTERNET`) a partir da agenda secundária `TaskTasker` usando o Protocolo V2 (`!cor`, `!nota:`, `!sub:`, `!mini:`), entrada direta em *Manhã/Tarde/Noite*, soberania local (*Import-Once + Tombstone*) e fila diferida com alarme para tarefas brancas futuras.
- **Backup Portátil e Exportação:**
  - Backup completo **`.ZIP`** com manifesto versionado, verificação **SHA-256**, anexos de `task_images/` e proteção contra Zip-Slip;
  - Backup leve **`.JSON`** retrocompatível (`version: 6`, compatível com `v1–v6`);
  - Exportação estruturada em Texto, Markdown, JSON (`tasktasker.export.v1`), PDF 1.4 WinAnsi e PNG.
- **Sapinho `V00-B` Oficial:** 51 estados (`41` animações A–F + `10` transições T01–T10), 287 tiles deduplicados em atlas `1024×1152` RGBA (`4,50 MiB`), renderização nearest-neighbor em escala inteira (`2.0×` / `1.0×`), cache leve separado para microefeitos `16×16` (`~13 KiB`), configurações persistidas no Isar e modo estático/redução de movimento.
- **12 Temas (36 variantes):** todos validados em teste automatizado com contraste **WCAG AA ≥ 4.5:1**.

## Documentação e Auditorias

- Auditoria Integral V3 e matrizes: `docs/auditoria/`
  - [`PROGRESSO_EXECUCAO_V3.md`](docs/auditoria/PROGRESSO_EXECUCAO_V3.md)
  - [`PLANEJAMENTO_CICLO5_EXPANSAO.md`](docs/auditoria/PLANEJAMENTO_CICLO5_EXPANSAO.md)
- Pixel art e pipeline gratuito LibreSprite MCP: `docs/art/`
  - [`PIXEL_ART_PIPELINE.md`](docs/art/PIXEL_ART_PIPELINE.md)
  - [`LIBRESPRITE_MCP_SETUP.md`](docs/art/LIBRESPRITE_MCP_SETUP.md)
- Integração ChatGPT Plus & Google Calendar: `docs/integracao/`
  - [`PONTE_CHATGPT_GOOGLE_CALENDAR.md`](docs/integracao/PONTE_CHATGPT_GOOGLE_CALENDAR.md)

## Validação Local

```powershell
# Validar assets de pixel art (sem exigir LibreSprite instalado)
python tools/pixel_art/validation/validate_assets.py

# Análise estática e suíte de testes
flutter analyze
flutter test

# Build release Android
flutter build apk --release
```
