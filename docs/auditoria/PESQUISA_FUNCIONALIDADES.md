# TASKTASKER — PESQUISA DE FUNCIONALIDADES, AUTOMAÇÕES LOCAIS E REAVALIAÇÃO DA FASE 9 (CHATGPT PLUS / MCP)

**Data da pesquisa externa:** 16 de dezembro de 2026  
**Perfil-alvo:** Uso exclusivamente pessoal em smartphone Android (Samsung), 100% offline-first, estudante universitário + estagiário conciliando provas/trabalhos, estágio, treinos/hábitos e vida pessoal, com foco em **redução de carga cognitiva** e **custo operacional R\$ 0,00** (sem API paga de LLM).

---

## 1. Benchmark de Produtividade & Fatores Humanos (O Que Realmente Ajuda vs O Que Gera Burocracia)

Pesquisa comparativa baseada em padrões consolidados de Todoist, TickTick, Things 3, Microsoft To Do, Forest, Habitica e Finch (consulta web em `2026-12-16`: [Offline-First Flutter Productivity Architecture — Medium](https://medium.com), [Stackademic Offline-First Patterns](https://stackademic.com)):

| App de Referência | Padrão de Maior Valor para o TaskTasker | O Que **Evitar** Copiar |
|---|---|---|
| **Todoist** | **Quick Add com parsing local leve** (*"Estudar cálculo amanhã 19h !!"* → data + hora + prioridade por regex 100% offline) + botão `+` universal em 1–2 toques. | Projetos aninhados demais, etiquetas infinitas e filtros complexos que exigem manutenção diária. |
| **TickTick** | **Widget de tela inicial Android + Pomo/Foco com notificação real de término** + reagendamento em 1 toque (*"Hoje / Amanhã / Próx. Semana"*) direto na lista de atrasadas. | Excesso de módulos (Matriz Eisenhower, Kanban, Notas, Calendário completo) que inflam a UI. |
| **Things 3** | **Separação limpa entre Inbox, Hoje e Qualquer Dia (FDS)** + revisão rápida noturna ("O que ficou pendente? Mover para amanhã em 1 toque"). | Rigidez de hierarquia Áreas/Projetos desnecessária para rotina pessoal ágil. |
| **Microsoft To Do** | **"Meu Dia" sem culpa** — sugestões inteligentes do que puxar para hoje sem transformar tarefas antigas em parede punitiva de atraso. | Falta de gamificação e notificações fracas. |
| **Forest** | **Sessão de foco com recompensa visual proporcional à duração** (ex.: Sapinho concentrado 15/25/45/60 min + notificação real ao concluir mesmo com tela bloqueada). | Bloqueio invasivo de acessibilidade ou moeda paga. |
| **Finch** | **Mascote empático, sem culpa e com micro-recompensas gentis** (nunca "morre" nem pune dias sem uso; incentiva começar pequeno). | Energia/moedas artificiais, lojas de roupas e missões diárias que viram "outra obrigação". |
| **Habitica** | **Sensação de progressão de RPG** (níveis e títulos). | **Punição de HP/morte do personagem** quando falha hábito — comprovadamente aumenta ansiedade e abandono em semanas de prova. |

---

## 2. Novas Funcionalidades Recomendadas para Uso Pessoal (Custo Zero, 100% Offline)

### 2.1. Integrações Nativas Android de Altíssimo Retorno (Flutter)

1. **Widget de Tela Inicial Android (`home_widget`)** — *Alta prioridade após estabilização*
   - **Fonte (`2026-12-16`):** Documentação `home_widget` (pub.dev / Flutter Android AppWidgets).
   - **Por que resolve esquecimento real:** elimina o maior ponto de falha do uso pessoal — **lembrar de abrir o app**. Mostra na tela inicial do Samsung: progresso de hoje (`X/Y`), próximas 3 tarefas (destacando vermelhas) e atalho `+` direto para captura rápida ou concluir sem abrir o app inteiro.
   - **Custo/Offline:** 100% gratuito, zero nuvem, sincronizado localmente a cada escrita no Isar via `SharedPreferences` compartilhado com `AppWidgetProvider` em Kotlin.

2. **Compartilhar de Qualquer App para o TaskTasker (`receive_sharing_intent`)** — *Quick Win pós-hardening*
   - **Fonte (`2026-12-16`):** Padrão Android `ACTION_SEND` + `receive_sharing_intent` em Flutter.
   - **Caso de uso real:** recebeu uma mensagem no WhatsApp do estágio, um link de artigo da faculdade ou PDF de trabalho → toca em **Compartilhar → TaskTasker** → abre o modal de Captura Rápida já preenchido com o texto/link para salvar na Inbox, Hoje ou Fim de Semana em 2 toques.

3. **Quick Add Inteligente 100% Offline (Regex Determinístico PT-BR)**
   - Ao digitar na captura rápida: *"Entregar relatório amanhã 14h !!"* ou *"Prova sexta 08:30 vermelho"*, reconhece automaticamente chips editáveis (`Amanhã`, `14:00`, `Crítica`) com regex puro em Dart (<150 LOC, zero IA, zero internet, latência <1ms).

4. **Reagendamento 1-Toque no Radar + Revisão Rápida "Fim do Dia"**
   - No Radar, botão direto em cada card atrasado: `Hoje` / `Amanhã` / `Escolher data` / `FDS`.
   - Na Revisão do Dia, botão **"Mover pendentes de hoje para Amanhã"** em 1 toque (reduzindo a carga cognitiva de semanas pesadas).

5. **Modo "Semana de Prova / Baixa Energia" (Filtro de Sobrevivência)**
   - Toggle opcional que oculta temporariamente tarefas comuns/secundárias da visão de hoje, mostrando apenas **Vermelhas críticas + Hábitos essenciais**, com fala acolhedora do Sapinho (evita paralisia por excesso de tarefas acumuladas).

---

## 3. Automações Locais Gratuitas (Determinísticas) vs Inteligência Artificial

**Princípio de engenharia:** *Nunca usar LLM ou nuvem para algo que uma regra determinística local resolve em 1 milissegundo, offline e de graça.*

| Automação Útil | Precisa de IA? | Solução Local Gratuita (100% Offline) |
|---|---|---|
| Preparar rotina do dia e carregar hábitos elegíveis | **Não** | `ensureTodayRoutinePrepared()` + `BlueCadence` (já existe; precisa apenas de correções de borda). |
| Injetar tarefas FDS no sábado/domingo mesmo sem abrir o app | **Não** | Estender `WorkManager` matinal de sábado/domingo para materializar tarefas FDS elegíveis. |
| Notificação de fim de sessão Pomodoro com tela bloqueada | **Não** | `AlarmService.zonedSchedule` agendado no `_startTimer()` da `FocusScreen`. |
| Detectar "acúmulo perigoso" (3+ vermelhas vencendo na mesma semana) | **Não** | Regra determinística no `radarProvider` + alerta visual na Home + reação `c06_worried → c08_determined` do Sapinho. |
| Detectar hábito falhando há 3+ dias e sugerir reduzir cadência (diário → dia sim/não) | **Não** | Query simples no histórico de 7 dias + card gentil não-punitivo na `BlueTasksManagerScreen`. |
| Sugerir divisão ideal ao mover da Inbox (`Manhã`/`Tarde`/`Noite`) conforme hora atual | **Não** | 5 linhas de código: `<12h → Manhã`, `12–17h → Tarde`, `>=18h → Noite` (com chips clicáveis). |
| Quebrar um trabalho acadêmico complexo em subtarefas / reorganizar semana caótica por conversa | **Sim (onde IA brilha!)** | Exportar JSON estruturado (`tasktasker.export.v1`, já pronto!) → colar no ChatGPT Plus ou futuramente conectar via MCP (Seção 4). |

---

## 4. Reavaliação Atualizada da Fase 9 — Integração com ChatGPT Plus, Custom MCP e OpenAI Apps SDK (Dezembro 2026)

### 4.1. O Que Mudou na Plataforma OpenAI (Verificado em `2026-12-16`)

Pesquisa realizada em `2026-12-16` nas documentações e referências oficiais da OpenAI:
- **OpenAI Developers / ChatGPT Connectors & Custom MCP (`openai.com`, `2026-12-16`):** O ChatGPT suporta conexões a **servidores MCP remotos customizados** (via Streamable HTTP / SSE) com suporte completo a ferramentas de **leitura (`read`) e escrita (`write`)** quando ativado o **Developer Mode** nas configurações do ChatGPT.
- **Planos elegíveis (`openai.com`, `peliqan.io`, `2026-12-16`):** Suportado em contas **ChatGPT Plus, Pro, Business, Enterprise e Edu** na web/desktop, com confirmação explícita de segurança antes de ações de escrita críticas (alteração/exclusão de dados).
- **OpenAI Apps SDK (`openai.com`, `composio.dev`, `2026-12-16`):** Funciona como uma camada sobre o protocolo MCP padrão que permite, além de tools/resources MCP, renderizar widgets de UI dentro do ChatGPT (focado em apps publicados ou workspaces; para uso estritamente pessoal, um **Custom MCP Connector em Developer Mode** já entrega 100% da utilidade sem precisar publicar app).
- **Requisito obrigatório de rede (`openai.com`, `2026-12-16`):** O ChatGPT na nuvem **não acessa `localhost` do celular Android** diretamente. Exige um endpoint HTTPS público (com OAuth 2.1 ou autenticação por token/mixed) ou um **Secure MCP Tunnel** apontando para um servidor acessível.

### 4.2. Análise Realista de Custo Zero, Infraestrutura e Riscos

Como o TaskTasker hoje é **100% local no Isar do celular (sem backend e sem permissão `INTERNET` no release)**, qualquer integração real (leitura + escrita) com o ChatGPT Plus exige **duas peças**:
1. **Sincronização do app Android ↔ Banco na nuvem** (exige adicionar `INTERNET`, fila de sync offline-first, resolução de conflitos e autenticação pessoal).
2. **Servidor MCP remoto HTTPS** que lê/escreve nesse banco na nuvem em nome do usuário.

Avaliação da pilha gratuita em `2026-12-16` (fontes: `supabase.com`, `cloudflare.com`):

| Componente Gratuito | Limite Real no Plano Free (`2026-12-16`) | Armadilha / Risco Operacional |
|---|---|---|
| **ChatGPT Plus (já assinado pelo usuário)** | Usa sua assinatura existente — **R\$ 0,00 em tokens de API OpenAI**! | Custom MCP exige Developer Mode; recursos em Developer Mode podem mudar rapidamente pela OpenAI; uso no app mobile do ChatGPT ainda é secundário ao web/desktop. |
| **Cloudflare Workers + D1 (SQLite) Free** | **100.000 requisições/dia**, `10 ms` CPU/req, D1 SQLite gratuito + suporte nativo a Remote MCP + OAuth (`workers-oauth-provider`). **NÃO pausa por inatividade!** | Exige conta Cloudflare e manutenção de um pequeno projeto TypeScript/Worker. |
| **Supabase Free (Postgres + Auth OAuth 2.1)** | Postgres + RLS + Auth OAuth 2.1 nativo grátis. | **ARMADILHA REAL (`supabase.com`, `2026-12-16`):** projetos Free são **pausados automaticamente após 7 dias de inatividade** no banco! Para uso pessoal com pausas em férias/semanas offline, D1 (Cloudflare) é mais resiliente que Supabase Free. |

### 4.3. Comparação de 3 Caminhos para Integração com IA

| Caminho | Como Funciona | Custo | Complexidade / Risco | Privacidade | Veredito |
|---|---|---:|---:|---|---|
| **Nível 1 — Import/Export JSON Estruturado Bidirecional (Offline)** | Já existe export `tasktasker.export.v1` com modo privacidade! Falta apenas um botão **"Importar tarefas de JSON/Texto (ChatGPT)"** no app com tela de preview/confirmação antes de gravar no Isar. | **R\$ 0** | **Muito Baixa** (1–2 dias, zero backend, mantém app 100% offline sem `INTERNET`) | **Máxima** (usuário escolhe o que cola) | **ALTAMENTE RECOMENDADO (curto prazo)** |
| **Nível 2 — Custom MCP Server Pessoal (Cloudflare Workers + D1 + OAuth 2.1 + Sync Offline-First)** | App sincroniza delta com D1 quando online; ChatGPT Plus (Developer Mode) chama MCP (`list_today`, `list_overdue`, `create_task`, `reschedule_task`, `complete_task`) com confirmação de escrita. | **R\$ 0** (Workers Free + D1 Free + ChatGPT Plus) | **Alta** (exige sync offline-first com resolução de conflitos, auth OAuth 2.1, permissão `INTERNET` no APK, manutenção de backend) | **Boa** se OAuth 2.1 + modo privacidade (excluir notas/fotos do sync) | **VIÁVEL APENAS APÓS ESTABILIZAÇÃO TOTAL (Fase 9 futura)** |
| **Nível 3 — OpenAI API direta dentro do app Flutter** | App chama `Responses API` direto. | **Pago** (tokens por uso + risco de chave vazada no APK) | Média | Média | **REJEITADO** (viola requisito de custo zero) |

### 4.4. Recomendação Clara sobre a Fase 9

- **NÃO iniciar sincronização em nuvem nem servidor MCP agora.** Enquanto o modelo local ainda clona tarefas diariamente, `ActionBroadcastReceiver` está ausente e o `RoutineService` tem 2.189 LOC, adicionar sync bidirecional com nuvem multiplicaria exponencialmente a chance de duplicação e corrupção de tarefas.
- **Entregar o Nível 1 ("Importar plano do ChatGPT via JSON/Clipboard com preview")** como ponte imediata 100% offline: você exporta seu resumo sanitizado (`tasktasker.export.v1`), pede ao ChatGPT Plus para organizar sua semana ou quebrar um trabalho da faculdade em subtarefas no mesmo schema JSON, e cola de volta no TaskTasker com 1 toque e validação visual.
- **Deixar o Nível 2 (Cloudflare Workers + D1 + Custom MCP no ChatGPT Plus)** como Fase 9 opcional **somente depois** da estabilização completa e da homologação física no Samsung.
