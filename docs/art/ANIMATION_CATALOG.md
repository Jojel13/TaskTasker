> **Nota Histórica (Arquivado):** Este catálogo documenta os 10 estados / 40 quadros da versão v1.1 (**arquivada**). O catálogo runtime vigente é o **V00-B Oficial** com **51 estados** (41 animações A–F + 10 transições T01–T10, 445 slots / 287 tiles únicos) definido em `assets/pixel_art/mascot/animations/mascot_atlas.json` (`schemaVersion: 2`).

# Catálogo de Animações e Máquina de Estados — Sapinho (v1.1 Arquivada)

O spritesheet runtime [`assets/pixel_art/mascot/spritesheets/sapo_mascot_sheet.png`](../../assets/pixel_art/mascot/spritesheets/sapo_mascot_sheet.png) (`512×320`, grade `8×5`) contém **40 quadros exclusivos** (`64×64`) organizados em **10 estados** com durações variáveis por quadro (`durationMs`), descritos em [`mascot_atlas.json`](../../assets/pixel_art/mascot/animations/mascot_atlas.json).

---

## 1. Tabela de Estados e Timing Variável

| Estado (`tag`) | Quadros | Durações por Quadro (`ms`) | Loop | Prioridade | Cooldown (`ms`) | Próximo Estado | Evento / Gatilho no App |
| :--- | :---: | :--- | :---: | :---: | :---: | :--- | :--- |
| `idle` | `00–03` | `920, 230, 680, 240` | Sim | `0` | `0` | `idle` | Estado base de repouso (respiração orgânica com *holds*) |
| `blink` | `04–06` | `55, 115, 65` | Não | `1` | `2200` | `idle` | Piscada natural probabilística em `idle` (meia-pálpebra → fechado → meia) |
| `curious_look` | `07–10` | `100, 640, 110, 640` | Não | `2` | `4500` | `idle` | Olhar curioso esquerda/direita com deslocamento de cabeça (`±1px`) |
| `curious_scratch` | `11–14` | `145, 145, 145, 230` | Não | `2` | `6000` | `idle` | Gesto assinatura de coçar a barriga (resgatado de `saposapinho.gif`) |
| `sleep` | `15–17` | `1150, 460, 980` | Sim | `3` | `0` | `sleep` | Inatividade prolongada (`48s`) — acompanhado por `pixel_zzz` |
| `wake` | `18–20` | `115, 240, 145` | Não | `4` | `1000` | `idle` | Acordar com *squash* de antecipação e espreguiçada ao receber toque/evento |
| `focus` | `36–39` | `960, 250, 780, 250` | Sim | `5` | `0` | `focus` | Modo Foco ativo em `FocusScreen` (faixa Hachimaki com cauda em movimento secundário) |
| `task_complete` | `26–29` | `75, 165, 300, 120` | Não | `6` | `500` | `idle` | Conclusão proporcional de tarefa/subtarefa/hábito (`+XP` comum) com piscadela e joinha + `pixel_star` |
| `pet` | `21–25` | `85, 145, 260, 95, 420` | Não | `7` | `400` | `idle` | Toque direto no mascote (antecipação → salto feliz → pouso amortecido) + `pixel_heart` |
| `celebrate` | `30–35` | `95, 110, 185, 185, 105, 125` | Não (`2` ciclos) | `8` | `800` | `idle` | Level-Up (`XpBar` protegido por `LevelUpCelebrationGuard` / N-11) e conclusão 100% da rotina |

---

## 2. Princípios de Animação Aplicados

- **Antecipação e *Squash & Stretch*:** presentes em `wake`, `pet`, `task_complete` e `celebrate` (agachamento pré-salto com sombra alargada, alongamento vertical no impulso e amortecimento no pouso).
- **Ação Secundária e *Follow-Through*:** sombra no chão contrai proporcionalmente à altura do salto; fitas do Hachimaki flutuam em fase defasada da respiração no modo `focus`; braços descem suavemente após o ápice em `celebrate`.
- ***Holds* Intencionais e Variedade Não-Mecânica:** `idle` alterna *holds* de `920ms`/`680ms` com transições de `230ms`/`240ms`, e microações (`blink`, `curious_look`, `curious_scratch`) disparam em intervalos aleatórios controlados com *cooldown*.
- **Comunicação Sem Culpa Emocional:** não há estados de punição, tristeza excessiva ou cobrança ao usuário por tarefas atrasadas.

---

## 3. Microefeitos `16×16` Coordenados (`effects_atlas.json`)

| Sprite | Dimensão | Quadros e Durações | Uso no Aplicativo |
| :--- | :---: | :--- | :--- |
| `pixel_heart` | `16×16` | `3` quadros (`160, 190, 150ms`) | Corações pulsantes ao tocar no Sapinho (substitui `Icons.favorite` vetorial) |
| `pixel_star` | `16×16` | `4` quadros (`120, 140, 190, 130ms`) | Brilhos em `task_complete`, `celebrate`, modal de Level-Up e banner 100% na Home |
| `pixel_zzz` | `16×16` | `3` quadros (`420, 420, 540ms`) | Indicador flutuante discreto quando Sapinho entra em `sleep` |
| `pixel_flame` | `16×16` | `3` quadros (`130, 130, 130ms`) | Ícone de streak na Home (substitui emoji Unicode `'🔥'`) |

---

## 4. Prévias Animadas (`.gif`)

- [`sapo_idle_curious.gif`](previews/sapo_idle_curious.gif)
- [`sapo_pet_happy.gif`](previews/sapo_pet_happy.gif)
- [`sapo_celebrate.gif`](previews/sapo_celebrate.gif)
- [`sapo_focus.gif`](previews/sapo_focus.gif)
- [`sapo_sleep_wake.gif`](previews/sapo_sleep_wake.gif)
