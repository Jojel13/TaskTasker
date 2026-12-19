# TaskTasker — Planejamento Técnico do Ciclo 5 (Expansão Offline e Integração com IA)

> **Escopo:** Este documento é **exclusivamente de planejamento técnico**. Nenhuma dependência ou código de produção do Ciclo 5 foi alterado na branch `feat/v3-alternativa-b-estabilizacao`. A execução só deve começar **após a homologação física no dispositivo Samsung**.

---

## 1. Objetivos do Ciclo 5

Reduzir ainda mais a carga cognitiva de captura e planejamento diário preservando integralmente:
- Funcionamento **100% offline** (sem backend obrigatório, sem APIs pagas, sem nuvem compulsória);
- Identidade visual e os **12 temas WCAG AA**;
- Dados existentes no banco **Isar** (`schemaVersion >= 5`);
- Mascote **Sapinho `V00-B` Oficial**.

---

## 2. Frente 5.1 — Widget Nativo Android (`home_widget`)

### Valor de Produto
Visualizar rapidamente as próximas tarefas críticas/hoje e abrir a captura rápida sem precisar navegar por várias telas.

### Arquitetura Recomendada
- Dependência sugerida: `home_widget` (gratuita, open-source).
- **Fluxo de dados (somente leitura no Android nativo):**
  1. Um sincronizador leve `HomeWidgetSyncService` (acionado após `RoutineService` mutar tarefas e em `WidgetsBindingObserver.resumed`) serializa um JSON compacto (`<= 4 KiB`) em `SharedPreferences` via `HomeWidget.saveWidgetData`:
     - `todayCompleted`, `todayTotal`, `overdueCriticalCount`, `streakDays`, top 5 tarefas pendentes (`title`, `color`, `dueDate`, `alarmTime`), `themeAccentHex`, `updatedAtIso`.
  2. Um `AppWidgetProvider` Kotlin (`TaskTaskerHomeWidgetProvider.kt`) renderiza via `RemoteViews` (zero WebView, zero consumo contínuo de bateria).
  3. **Ações seguras:**
     - Toque no cabeçalho → abre `MainWrapper` (aba Hoje).
     - Toque em `+` → abre `InboxSheet` via deep link `tasktasker://quick-add`.
     - Toque em item crítico → abre `TaskTreeScreen` via `tasktasker://task/<id>`.
     - *(Opcional v5.2)* Marcar tarefa concluída diretamente no widget via `HomeWidgetBackgroundCallback` reutilizando `RoutineService.completeTask` + `notifyMainIsolateDataChanged()`.

### Riscos e Mitigações
- **Isolate de background:** nunca chamar `ref.read(...)` no callback; abrir `Isar` em `try/finally` igual ao `callbackDispatcher` do WorkManager.
- **Privacidade na tela inicial:** respeitar preferência `hideSensitiveOnWidget` (exibir apenas contagem agregada se ativada).

### Critérios de Aceitação
- Widget atualiza em `< 2s` ao concluir/adicionar tarefa no app.
- Nenhuma falha fatal caso o usuário remova ou redimensione o widget no launcher One UI (Samsung).
- Teste unitário validando o payload JSON gerado pelo `HomeWidgetSyncService`.

---

## 3. Frente 5.2 — Captura Rápida via Compartilhamento Android (`receive_sharing_intent`)

### Valor de Produto
Enviar textos, links de aulas, listas do WhatsApp ou respostas do ChatGPT diretamente para a **Caixa de Entrada (Inbox)** do TaskTasker usando o menu nativo *Compartilhar* do Android.

### Arquitetura Recomendada
- Dependência sugerida: `receive_sharing_intent` (configurada com `<intent-filter>` `ACTION_SEND` / `text/plain` em `MainActivity`).
- **Fluxo:**
  1. Ao receber texto compartilhado (cold start ou warm start), exibir um modal compacto de **pré-visualização** (`SharedCaptureSheet`) antes de persistir:
     - Título pré-preenchido (primeira linha) ou opção *"Criar 1 tarefa por linha"* quando houver múltiplas linhas.
     - Destino: `Inbox` (padrão), `Hoje (Manhã/Tarde/Noite)` ou `Fim de Semana`.
     - Prioridade sugerida (`standard`, `yellow`, `red`).
  2. Persistência exclusivamente via `RoutineService.addInboxTask(...)` ou delegados existentes.

### Riscos e Mitigações
- **Duplicação em rotação/resume:** chamar `ReceiveSharingIntent.instance.reset()` imediatamente após consumir a intent.
- **Texto gigante:** truncar título em 160 caracteres e armazenar eventual conteúdo excedente na primeira subtarefa ou nota (quando o campo existir).

---

## 4. Frente 5.3 — Importador Estruturado Offline de Planos do ChatGPT (JSON / Markdown)

### Valor de Produto
O usuário pode planejar a semana/disciplina no ChatGPT, copiar o resultado em **JSON (`tasktasker.export.v1`)** ou **Markdown checklist** e importar em segundos para o TaskTasker **sem API key, sem custo e sem rede**.

### Contrato JSON Sugerido (`tasktasker.import.v1` / compatível com `tasktasker.export.v1`)
```json
{
  "schema": "tasktasker.export.v1",
  "tasks": [
    {
      "title": "Estudar Transformada de Laplace",
      "priority": "red",
      "dueDate": "2026-12-22",
      "target": "today_morning",
      "subtasks": [
        {
          "title": "Revisar tabela de propriedades",
          "miniTasks": [{ "title": "Resolver 3 exemplos" }]
        }
      ]
    }
  ]
}
```

### Arquitetura Recomendada
- Serviço puro e testável: `lib/core/services/plan_import_service.dart` (zero dependência de UI).
- **Parsers suportados:**
  1. JSON `tasktasker.export.v1` / `tasktasker.import.v1` (reaproveita o mesmo contrato de `ShareExportService`!).
  2. Markdown com checkboxes (`- [ ]`, `  - [ ]`, `    - [ ]`), inferindo profundidade de `Task` → `Subtask` → `MiniTask`.
- **Regras de segurança e integridade:**
  - **Pré-visualização obrigatória:** listar todas as tarefas/subtarefas/mini-tasks, prioridades, datas e destino antes de gravar qualquer linha no Isar.
  - **Detecção de duplicatas:** avisar se já existe tarefa ativa com mesmo `rootId` ou título idêntico no dia/Inbox (usuário escolhe *Pular* ou *Importar mesmo assim*).
  - **Escrita atômica:** gravar todo o lote selecionado em uma única `isar.writeTxn` dentro de `RoutineService`, gerando novos `rootId` UUIDv4 quando ausentes.
  - **Zero execução arbitrária:** validar tipos estritamente, ignorar campos desconhecidos, limitar lote (ex.: máx. 200 tarefas por importação).
  - **Prompt pronto:** botão *"Copiar Prompt para ChatGPT"* na tela de importação para o usuário colar junto com suas obrigações.

### Critérios de Aceitação
- Round-trip `ShareExportService.buildStructuredJson(...)` → `PlanImportService.parse(...)` preserva 100% de títulos, prioridades, datas, subtarefas e mini-tasks.
- Entradas malformadas exibem mensagem clara em português sem tocar no banco.
- Testes unitários cobrindo JSON válido, JSON inválido, Markdown aninhado, detecção de duplicata e limite de lote.

---

## 5. Ordem Recomendada de Execução (Após Homologação Samsung)

1. **5.3 Importador Offline JSON/Markdown** (menor risco, zero mudança nativa Android, reaproveita `ShareExportService`).
2. **5.2 Captura via Compartilhamento Android** (mudança mínima no `AndroidManifest.xml`).
3. **5.1 Widget Nativo Android** (exige código Kotlin + testes em dispositivo Samsung One UI).

## 6. Proposta Futura Adicional de Schema (`awardedXp`)
Conforme registrado na investigação do histórico de XP (`commit 529d4c2e`), avaliar em uma migração futura adicionar `int? awardedXp` em `Task`, `Subtask` e `MiniTask` para que estornos de XP reflitam exatamente o valor creditado no momento da conclusão — permitindo ajustar livremente pesos de XP (`Subtask` vs `MiniTask`) sem causar assimetria retroativa.
