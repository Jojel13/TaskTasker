# TASKTASKER — FASE ARTÍSTICA 1: AUDITORIA, RECUPERAÇÃO HISTÓRICA E EXPLORAÇÃO DE DESIGN DO SAPINHO

> **Branch experimental:** `art/sapinho-exploracao-de-design` (baseada em `feat/fases-3-a-7-estabilizacao-operacional` @ `c08c01a`)  
> **Escopo:** Somente auditoria, recuperação histórica e exploração visual (V00 + Atual + 8 conceitos V01–V08). **Nenhum arquivo de produção (`lib/`, `assets/pixel_art/`, `pubspec.yaml`, testes ou APK) foi modificado.**

---

## 1. Auditoria Técnica do Projeto e Integração do Mascote

- **Stack confirmada:** Flutter / Dart `^3.11.5`, Riverpod `^2.5.1`, Isar `^3.1.0`, `flutter_animate ^4.5.0`, offline-first, 12 temas em `AppThemeData` (`lib/core/theme/theme_config.dart`), versão atual `1.1.0+2`.
- **Onde o mascote é exibido em produção:**
  1. `XpDashboardScreen` (`lib/features/dashboard/xp_dashboard_screen.dart:88`) — `SapoMascotWidget(size: 128)` (escala inteira `2x` de `64×64` dentro de container circular com balão de fala abaixo e botão de redução de movimento no AppBar).
  2. `XpBar` Level-Up Overlay (`lib/shared/widgets/xp_bar.dart:122`) — `SapoMascotWidget(size: 112, forcedState: 'celebrate', interactive: false)` cercado por 8 `PixelEffectSprite('pixel_star')`.
  3. `FocusScreen` (`lib/features/focus/focus_screen.dart:402`) — estado contextual `focus`.
  4. `WeeklySummaryScreen` (`lib/features/weekly_summary/weekly_summary_screen.dart:432`) — resumo semanal.
- **Renderização e ciclo de vida (`lib/shared/widgets/sapo_mascot_widget.dart` + `mascot_atlas.dart` + `mascot_state_controller.dart`):**
  - Usa spritesheet único `assets/pixel_art/mascot/spritesheets/sapo_mascot_sheet.png` (`64×64` nativo, 40 quadros, 10 estados) renderizado com `FilterQuality.none` (nearest-neighbor) e `RepaintBoundary`.
  - Máquina de estados (`MascotStateMachine`) desacoplada do Isar (read-only), reagindo a `recentXpEventsProvider` (conclusão de tarefas/100% rotina), `userProfileProvider` (level-up), toque direto (`triggerPet` + `pixel_heart`) e inatividade (`sleep` após 48s + `pixel_zzz`).
  - Redução de movimento (`mascotReduceMotionProvider` + `MediaQuery.maybeDisableAnimationsOf`) congela no quadro `0` e cancela timers automaticamente.
  - **Restrição espacial importante observada:** na tela principal do mascote (`XpDashboardScreen`), ele vive dentro de um **círculo `ClipOval` de `128px`** com `4%` de padding. Por isso, designs muito baixos sem centralização vertical deixam espaço morto no topo, enquanto designs compactos e arredondados preenchem o avatar com harmonia superior.

### Ferramentas Artísticas Validadas (100% Gratuitas e Locais)
- **LibreSprite v1.3 CLI:** instalado localmente fora do repositório (`%USERPROFILE%\.local\tools\libresprite-v1.3\libresprite.exe`).
- **Servidor `libresprite-mcp` (stdio local):** validado em tempo real nesta fase com chamadas reais `get_pixel` em `art_source/mascot/legacy/sapo_frame_1.png` (`RGBA(63, 98, 48, 255)`), `art_source/mascot/concepts/v01_original_refined/v01_original_refined.ase` (`RGBA(146, 220, 116, 255)`) e `art_source/mascot/concepts/v02_round/v02_round.ase` (`RGBA(154, 228, 126, 255)`).
- **Pipeline híbrido:** `tools/pixel_art/ase_builder.py` (criação de `.ase` multicamadas/tags/paletas + `.gpl`/`.json` RGB565) + Python/Pillow (venv isolado) + `libresprite-mcp` (validação real de camadas e pixels). Nenhuma API paga ou serviço externo foi utilizado.

---

## 2. Recuperação Histórica e Diagnóstico Artístico (`V00` vs. Atual v1.1)

Os recursos originais foram recuperados sem sobrescrever o legado (`art_source/mascot/legacy/` → cópia de controle em `art_source/mascot/concepts/v00_original_reference/`):
- **Mai/2026 (`eb309ec` / `52e0edd`):** `saposapinho.gif` (`64×64`, 15 quadros) e `sapo_frame_1..11.png` (4 quadros únicos reais: `frame_1` piscando, `frame_2` neutro olhos abertos, `frame_3` feliz boca aberta, `frame_5` coçando barriga).
- **Dez/2026 (`081b88f` / `87f34b2`):** Reformulação v1.1 (`sapo_mascot.ase`, 40 quadros, 10 estados, 5 camadas, 28 cores).

### Por que o Sapinho anterior (`V00`) era percebido como mais fofo?
| Aspecto | V00 Original (`sapo_frame_2.png`) | Atual v1.1 (`sapo_mascot_sheet.png`) | Diagnóstico da Perda |
| :--- | :--- | :--- | :--- |
| **Proporção (L × A)** | `45 × 51 px` (razão `0.882`) | `42 × 50 px` (razão `0.840`) | Estreitou cabeça e barriga, alongando a silhueta verticalmente |
| **Olhos** | Grandes, próximos, expressão meiga/inocente | Menores, mais separados e rígidos | Perdeu o apelo kawaii imediato em `1x` |
| **Tronco e Braços** | Tronco largo de "almofada", pés colados à barriga | Cintura mais fina, braços retos/humanoides nas laterais | Postura passou a lembrar boneco em pé rígido |
| **Paleta de Pele** | Verde-pistache luminoso e alegre (`14` cores) | Verde-musgo mais escuro e fechado | Menos leveza e calor afetivo |
| **Defeitos reais do V00** | Contorno `#000000` puro, pixel branco preso no braço esquerdo, 7/11 frames duplicados | Resolvidos tecnicamente | A correção técnica foi válida, mas alterou o charme da silhueta |

---

## 3. Estudo dos 8 Conceitos Propostos (`V01` a `V08`)

Todas as pranchas estão disponíveis em `docs/art/concepts/`:
- Linha do tempo histórica: [`timeline_v00_vs_current.png`](timeline_v00_vs_current.png)
- Folha comparativa principal (`V00`, `Atual`, `V01`–`V08`): [`mascot_comparison.png`](mascot_comparison.png)
- Folha de silhuetas monocromáticas: [`silhouette_comparison.png`](silhouette_comparison.png)
- Matriz de expressões (`8 × 4` poses): [`expression_comparison.png`](expression_comparison.png)
- Comparação de paletas: [`palette_comparison.png`](palette_comparison.png)
- Simulação no Dashboard (Dark Cyberpunk × Light Garden Zen): [`dashboard_mockups.png`](dashboard_mockups.png)

### Rodada de Revisão Visual Independente → Refinamento (Iteração 1 → Iteração 2)
O subagente **Revisor Visual Independente** avaliou a Iteração 1 e apontou 8 defeitos concretos que foram corrigidos integralmente antes desta apresentação:
1. `V00` de controle trocado de `sapo_frame_1` (olhos fechados) para `sapo_frame_2` (olhos abertos).
2. Eliminado o efeito de olho "arregalado/insetoide" (anel branco fino ao redor da pupila), substituído por olhos kawaii brilhantes (`V02/V03/V06/V08`), olhos clássicos de sapinho com esclera generosa (`V01/V04/V07`) e *catchlight* chunky (`V05`).
3. Contorno externo colorido escuro contínuo de `1px` em toda a silhueta (incluindo topo da cabeça), garantindo contraste sólido tanto no tema escuro quanto no claro.
4. Removido o pixel escuro órfão no meio da barriga (`V02/V06/V07`).
5. Expressões `Feliz`, `Sonolento` e `Curioso/Surpreso` ganharam variação de postura (braços erguidos, squash relaxado, boca `"o"` aberta) e ícones `zZ` (azul-celeste contornado) e `?` (amarelo-dourado contornado) legíveis até em `1x`.
6. Limpeza total do braço esquerdo e barriga de `V01`; eliminação de 100% dos mixels `1×1` no topo dos olhos de `V05`; separação luminosa das patas dianteiras em `V04`; mais saturação acolhedora no `V06`; enquadramento vertical harmonizado no círculo do Dashboard (`V02/V08`).
7. Quebra de palavras limpa (`textwrap`) nas descrições da matriz de expressões.

---

## 4. Matriz de Avaliação Ponderada (Pós-Refinamento — Escala 0 a 10)

> **Nota:** Esta matriz serve como apoio objetivo à sua decisão. A escolha final (ou a fusão de características entre dois ou mais conceitos na Fase 2) é exclusivamente sua.

| Conceito | Fofura / Carisma (25%) | Fidelidade V00 (20%) | Silhueta / Prop. (15%) | Expressividade (15%) | Pixel Art (10%) | Pot. Animação (10%) | Integração App (5%) | **Média Ponderada** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **V02 — Redondinho (Mochi)** | 9.5 | 7.8 | 9.2 | 9.0 | 8.8 | 9.2 | 9.0 | **8.93** |
| **V07 — Atual Corrigido** | 8.6 | 9.0 | 8.6 | 8.6 | 8.6 | 8.8 | 9.0 | **8.73** |
| **V01 — Original Refinado** | 8.4 | 9.6 | 8.4 | 8.5 | 8.4 | 8.5 | 8.8 | **8.72** |
| **V06 — Cozy** | 8.8 | 8.0 | 8.6 | 8.7 | 8.6 | 8.6 | 8.8 | **8.55** |
| **V05 — Tamagotchi** | 8.5 | 7.6 | 8.6 | 9.2 | 8.6 | 9.0 | 8.6 | **8.51** |
| **V04 — Sentado** | 8.4 | 7.5 | 8.8 | 8.4 | 8.5 | 8.2 | 8.6 | **8.29** |
| **V03 — Chibi** | 8.8 | 6.5 | 8.0 | 8.8 | 8.5 | 8.6 | 8.6 | **8.16** |
| **V08 — Gotinha (Autoral)** | 8.9 | 6.2 | 8.4 | 8.7 | 8.6 | 8.4 | 8.2 | **8.08** |

### Pontos Fortes, Pontos Fracos e Sugestões de Combinação

- **V01 — Original Refinado:**
  - *Fortes:* Máxima fidelidade ao Sapinho original (`V00`), silhueta limpa sem artefatos, verde-pistache alegre.
  - *Fracos:* Menos "bolinha/mochi" que V02; olhos clássicos têm um pouco menos apelo kawaii que os olhos brilhantes escuros.
  - *Refinamento possível:* Combinar a silhueta/braços do V01 com os olhos brilhantes do V02.
- **V02 — Redondinho (Mochi):**
  - *Fortes:* Maior fator fofura/carisma instantâneo, corpo compacto esférico muito fácil de animar (squash & stretch natural), patinhas recolhidas adoráveis e ótimo destaque nos 12 temas.
  - *Fracos:* Afasta-se um pouco dos braços laterais clássicos do V00.
  - *Refinamento possível:* Testar uma versão levemente mais larga na cabeça ou com olhos clássicos caso prefira mais proximidade com o V00.
- **V03 — Chibi:**
  - *Fortes:* Rosto muito expressivo e juvenil, excelente para animações de comemoração e toque.
  - *Fracos:* Corpo mais estreito (`W/H 0.77`) e estética mais distante da silhueta clássica de sapo gordinho.
- **V04 — Sentado:**
  - *Fortes:* Leitura mais autêntica de sapo real descansando; já nasce em postura de antecipação para pulos.
  - *Fracos:* Patas dianteiras apoiadas exigem mais quadros para transições de aceno/comemoração com braços erguidos.
- **V05 — Tamagotchi:**
  - *Fortes:* Leitura impecável em `1x` e ícones pequenos; estética virtual pet nostálgica; mais rápido e econômico para animar (e nativo para futuro ESP32-S3).
  - *Fracos:* Menos gradiente/suavidade orgânica em tamanhos grandes (`128px`).
- **V06 — Cozy:**
  - *Fortes:* Paleta verde-jardim e creme super acolhedora (zero fadiga visual), personalidade serena de companheiro de rotina.
  - *Fracos:* Silhueta um pouco mais vertical (`W/H 0.76`) que V02/V04.
- **V07 — Atual Corrigido:**
  - *Fortes:* Ponte direta entre o mascote atual em produção e a fofura do original; exige menos esforço de adaptação para o catálogo de 10 estados já existente.
  - *Fracos:* Menos ousado/esférico que V02 ou V08.
- **V08 — Gotinha (Autoral):**
  - *Fortes:* Design autoral memorável com bochechas fofas e paleta menta-lima refrescante.
  - *Fracos:* Distância maior da identidade verde-pistache original do TaskTasker.

---

## 5. Recomendação Técnica e Artística (para sua avaliação)

- Se você busca **máxima fofura, corpo redondinho compacto e apelo de mascote virtual**: **V02 (Redondinho / Mochi)** é o destaque mais forte — e pode facilmente incorporar pequenos ajustes do **V01** (como a paleta pistache) ou do **V06** (barriga creme suave).
- Se você busca **máxima fidelidade ao Sapinho antigo com acabamento limpo**: **V01 (Original Refinado)** ou **V07 (Atual Corrigido)** são as bases mais diretas.
- Se você busca **alma retrô de Tamagotchi com leitura perfeita em tamanho pequeno**: **V05 (Tamagotchi)** se destaca após a eliminação dos mixels.

---

## 6. Plano para a Fase Artística 2 (Aguardando sua Aprovação)

Assim que você escolher 1 conceito favorito (ou indicar uma combinação, ex.: *"corpo do V02 + paleta do V01 + olhos do V03"*):
1. Refinaremos iterativamente o vencedor em `art_source/mascot/concepts/` (proporções, olhos, boca, sombra, 12 temas);
2. Validaremos juntos o modelo oficial antes de avançar à Fase 3 (manual de identidade) e Fase 4 (catálogo de animações).
