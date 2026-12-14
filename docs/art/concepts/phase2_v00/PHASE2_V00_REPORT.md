# TaskTasker — Fase Artística 2: Restauração e Refinamento do Sapinho Original (`V00`)

**Branch:** `art/sapinho-exploracao-de-design`  
**Base de produção preservada:** `feat/fases-3-a-7-estabilizacao-operacional` (`c08c01a`)  
**Status:** Concluída — **aguardando decisão do usuário** antes da Fase Artística 3 (produção de animações definitivas e integração Flutter).  
**Escopo respeitado:** Zero alterações em `lib/`, `assets/pixel_art/`, `pubspec.yaml`, testes, banco Isar ou em `art_source/mascot/legacy/`. Nenhum push realizado.

---

## 1. Princípio Artístico e Auditoria Direta dos Pixels Originais (`V00`)

Seguindo integralmente sua decisão da Fase Artística 1, o **`V00` (Sapinho Original)** foi adotado como referência canônica. **Nenhuma variação foi reconstruída proceduralmente com elipses ou polígonos** e nenhuma derivação partiu de `V01–V08` ou da versão atual (`v1.1`). Todas as cinco variações (`V00-A` a `V00-E`), as 30 expressões estáticas e as 8 poses de movimento foram trabalhadas **diretamente sobre os pixels reais** recuperados de `art_source/mascot/legacy/`.

### Medidas reais confirmadas nos recursos históricos

A inspeção pixel a pixel de todos os 11 PNGs em `art_source/mascot/legacy/sapo_frame_1..11.png` e dos 15 quadros de `saposapinho.gif` confirmou **6 quadros PNG únicos reais** e **9 quadros únicos no GIF**:

| Arquivo legado | Conteúdo | Canvas | Bounding box ocupada | Razão L/A | Cores únicas (incl. sombra) |
|---|---|---:|---:|---:|---:|
| `sapo_frame_1.png` | Piscada (olhos fechados) | `64×64` | `45×51` | `0,882` | 14 |
| `sapo_frame_2.png` (**controle `V00-A`**) | Repouso (olhos abertos) | `64×64` | `45×51` | `0,882` | 16 |
| `sapo_frame_3.png` | Felicidade (boca aberta rosa) | `64×64` | `45×51` | `0,882` | 21 |
| `sapo_frame_5.png` / `frame_7.png` | Braço dobrado na barriga | `64×64` | `43×51` | `0,843` | 17 |
| `sapo_frame_11.png` | Agachamento original (`squash`) | `64×64` | `45×49` | `0,918` | 16 |

> **Nota técnica importante:** A auditoria anterior citava "14 cores" olhando `sapo_frame_1.png`. Na pose de olhos abertos (`sapo_frame_2.png`), há exatamente **16 cores** (13 intencionais + 3 ruídos de compressão com poucos pixels). O canvas total já é `64×64` com linha de chão estável em `y=58` e centro de simetria horizontal em `x=31.5`.

### Defeitos gráficos comprovados no `sapo_frame_2.png` original

1. **Mão/braço esquerdo corrompido (`x=9..19, y=38..49`):** apresentava riscos verticais pretos de rascunho (`BKBKBA`) e dois "fiapos" de 2px pendurados abaixo dos dedos, em contraste com a mão direita (`x=44..53, y=38..47`), que era limpa, redondinha e bem acabada.
2. **3 cores redundantes de ruído de compressão:** `#070707` (4 px), `#80AF6B` (2 px) e `#C7E8B6` (8 px), idênticas visualmente às cores principais da rampa (`#000000`, `#7FB666`, `#C4F6AE`).
3. **Assimetria acidental de 1–2 px no contorno do topo do olho direito (`y=10`, `y=15`).**
4. *(Em `sapo_frame_5.png`)* 1 pixel branco opaco `#FFFFFF` preso dentro da dobra do braço esquerdo.

---

## 2. Comparação das Cinco Variações (`V00-A` a `V00-E`)

Pranchas visuais geradas (todas em escala idêntica, mesma linha de chão `y=58` e nearest-neighbor puro):
- [v00_comparison_1x_4x_8x.png](file:///c:/project/TaskTasker/docs/art/concepts/phase2_v00/v00_comparison_1x_4x_8x.png)
- [v00_diff_maps.png](file:///c:/project/TaskTasker/docs/art/concepts/phase2_v00/v00_diff_maps.png)
- [v00_silhouettes.png](file:///c:/project/TaskTasker/docs/art/concepts/phase2_v00/v00_silhouettes.png)
- [v00_palettes.png](file:///c:/project/TaskTasker/docs/art/concepts/phase2_v00/v00_palettes.png)

| Variação | Nome | Bounding Box | Cores | Pixels alterados vs `V00-A` | O que muda e justificativa |
|---|---|---:|---:|---:|---|
| **`V00-A`** | **Original Restaurado** *(controle)* | `45×51` | 16 | `0 px` (`0,0%`) | Cópia fiel, pixel a pixel, de `sapo_frame_2.png` centralizada no canvas `64×64`. Preserva inclusive os defeitos históricos da mão esquerda para controle absoluto. |
| **`V00-B`** | **Restauração Técnica** | `44×51` | 13 | `82 px` (`4,9%`) | **95,1% dos pixels originais intocados.** Corrige exclusivamente os 3 defeitos comprovados: restaura a mão esquerda espelhando a mão direita limpa em torno de `x=31.5`, remove as 3 cores de ruído e corrige a assimetria de 1px na pálpebra direita. |
| **`V00-C`** | **Acabamento Artístico** | `44×51` | 16 | `1.618 px` (`97,4%` recolor) | Mantém a **silhueta 100% idêntica à `V00-B`**, substituindo o preto puro do contorno por verde-floresta seletivo (`#0E1E13` / `#1E3E22`), aplicando leve *hue-shifting* (sombra levemente mais fria, brilho mais quente) e suavizando a transição inferior da barriga. |
| **`V00-D`** | **Original mais Arredondado** | `44×51` | 13 | `99 px` (`5,9%`) | Parte da `V00-B` com ajustes sutis de proporção: bochechas `+1px` mais redondas (`y=20..23`) preservando as cúpulas dos olhos, lateral inferior da barriga `+1px` mais cheia e cantos inferiores das mãos suavizados em 1px. Continua imediatamente reconhecível como `V00`. |
| **`V00-E`** | **Original mais Expressivo** | `44×51` | 14 | `92 px` (`5,5%`) | **Corpo 100% idêntico à `V00-B` abaixo de `y=28`.** Refina apenas o rosto: brilho especular `1×1` centralizado dentro do núcleo preto de cada pupila em `(26,14)` e `(37,14)` (cercado por preto nos 4 lados cardeais, sem fundir com a esclera), sombra sutil `#D6ECD6` de 1px na pálpebra superior (`y=12`) e cantos do sorriso suavemente levantados em `(26,21)` e `(37,21)`. Sem blush permanente no repouso. |

---

## 3. Expressões Estáticas (5 variações × 6 expressões = 30 sprites)

Prancha completa: [v00_expressions_matrix.png](file:///c:/project/TaskTasker/docs/art/concepts/phase2_v00/v00_expressions_matrix.png)

Todas as 6 expressões foram editadas preservando a estrutura dos olhos, o sorriso característico em `v` e a identidade facial do `V00`:
1. **Repouso (`neutral`):** expressão calma, confiante e simpática do `V00`.
2. **Felicidade (`happy`):** olhos fechados em arco alegre `^ ^`, boca aberta rosa (inspirada diretamente no `sapo_frame_3.png` legado) e bochechas rosadas situacionais.
3. **Curiosidade (`curious`):** olhos arredondados abertos e inocentes com leve inclinação de sobrancelha direita e boca curiosa suave.
4. **Surpresa (`surprised`):** olhos bem abertos mantendo o topo arredondado (sem aspecto bravo) e boquinha em `"o"`.
5. **Sonolência (`sleepy`):** pálpebras baixas e expressão acolhedora de descanso.
6. **Concentração (`focused`):** olhar determinado e boca firme horizontal — sem blush conflitante.

---

## 4. Estudos de Movimento (8 poses-chave experimentais do `V00`)

Prancha completa: [v00_movement_poses.png](file:///c:/project/TaskTasker/docs/art/concepts/phase2_v00/v00_movement_poses.png)  
Arquivo editável multi-frame: [v00_movement_poses.ase](file:///c:/project/TaskTasker/art_source/mascot/concepts/phase2_v00/movement_poses/v00_movement_poses.ase)

Produzidas diretamente a partir dos pixels restaurados da `V00-B` (sem redesenhar a anatomia para facilitar código):
1. **Agachamento (`crouch`):** restauração direta do `sapo_frame_11.png` histórico (mão esquerda corrigida).
2. **Antecipação de salto (`jump_anticipation`):** compressão profunda com olhar levemente para cima antes do impulso.
3. **Salto no ar (`jump_air`):** corpo suspenso sobre sombra reduzida no chão, braços erguidos com alegria, expressão feliz e pés encolhidos.
4. **Aterrissagem (`jump_land`):** impacto sólido com *squash* horizontal mantendo a legibilidade da barriga e pés firmes.
5. **Sentado (`seated`):** postura natural relaxada no chão com as duas patinhas dianteiras apoiadas à frente da barriga e pés nas laterais.
6. **Dormindo (`sleeping`):** baseado diretamente no `sapo_frame_1.png` legado com boquinha relaxada e partículas `Zzz`.
7. **Acenando (`waving`):** braço direito erguido acenando com sorriso aberto e bochechas rosadas situacionais.
8. **Coçando a barriga (`scratching_belly`):** evolução limpa do gesto de `sapo_frame_5.png` com a patinha dobrada visivelmente apoiada sobre a barriga verde-clara.

---

## 5. Simulação no Dashboard (Tamanho Real `128px` — Tema Escuro × Claro)

Prancha completa: [v00_dashboard_mockups.png](file:///c:/project/TaskTasker/docs/art/concepts/phase2_v00/v00_dashboard_mockups.png)

Comparação fiel na escala exata `2x` (`128px`) do avatar circular do `XpDashboardScreen` em **Cyberpunk Dark** e **Garden Zen Light**:
- Em **ambos os temas**, `V00-A` evidencia o defeito na mão esquerda mesmo em tamanho real;
- **`V00-B`**, **`V00-D`** e **`V00-E`** mantêm contraste impecável tanto no fundo escuro quanto no fundo claro graças ao contorno preto limpo e à paleta pistache original;
- **`V00-C`** tem leitura suave e moderna no tema claro e ganha harmonia tonal, mas suaviza ligeiramente o contraste retro do traço preto no tema escuro;
- Em comparação à **`Atual v1.1`**, todas as variações `V00-B..E` recuperam imediatamente o carisma, a fofura, a cabeça larga e a postura acolhedora do personagem original.

---

## 6. Uso Efetivo do LibreSprite MCP e Arquivos Editáveis

O servidor local **LibreSprite MCP (`libresprite`)** foi utilizado ativamente durante a Fase 2 sobre os arquivos `.ase` gerados:
- `export_png` validou a integridade estrutural de `v00_b.ase` diretamente pelo binário LibreSprite v1.3;
- `get_pixel` confirmou ao vivo os pixels especulares `{"r": 255, "g": 255, "b": 255, "a": 255}` em `(26, 14)` e `(37, 14)` no arquivo editável `v00_e.ase`.

### Estrutura preservada em `art_source/mascot/concepts/phase2_v00/`

Cada variação (`v00_a/` a `v00_e/`) contém:
- `v00_x.ase` (arquivo mestre editável multi-frame com as 6 expressões + camada `GroundShadow` + paleta embutida);
- `palette.gpl` (GIMP/LibreSprite) e `palette.json` (RGB565 / RGBA);
- PNGs transparentes em `1x` e `4x` para cada uma das 6 expressões, mais `neutral_8x.png`;
- `diff_vs_v00a_1x.png` e `diff_vs_v00a_4x.png`;
- `DESIGN_CARD.md` documentando métricas e justificativas.

Complementos:
- `art_source/mascot/concepts/phase2_v00/movement_poses/` (`v00_movement_poses.ase` + `1x`/`4x` de todas as 8 poses);
- `art_source/mascot/concepts/phase2_v00/metrics_summary.json`;
- Script reproduzível: [generate_phase2_v00.py](file:///c:/project/TaskTasker/tools/pixel_art/generate_phase2_v00.py).

---

## 7. Revisão Artística Independente e Rodada de Polimento

Um subagente independente (`Independent Pixel Art Restoration Reviewer`) auditou todas as 7 pranchas da 1ª iteração com foco estrito em fidelidade ao `V00`, fofura, consistência facial e qualidade de pixel art (sem favorecer excesso de cores ou sombreamento).

### Defeitos encontrados na 1ª iteração e corrigidos antes desta entrega

1. **`V00-E` (olho e blush):** o brilho inicial tocava a borda da esclera ("pupila mordida") e o blush fixo conflitava com `Concentração` → **corrigido** movendo os brilhos para `(26,14)` e `(37,14)` (100% cercados por preto nos 4 lados) e tornando o blush exclusivamente situacional (`Felicidade`, `Acenando`).
2. **`V00-D` (bochechas e olhos):** a primeira versão achatava levemente a cúpula dos olhos e gerava quina nas bochechas → **corrigido** preservando intacto o topo dos olhos e suavizando a curva da bochecha em `y=20..23`.
3. **`V00-C` (contorno e barriga):** o contorno inicial ficava apagado no tema escuro e havia um degrau duro na barriga → **corrigido** com contorno `#0E1E13` mais firme e sombra inferior suave.
4. **Expressões `Curiosidade` e `Surpresa`:** a primeira versão tinha olhar enviesado e sobrancelha reta demais → **corrigidas** para manter o topo arredondado inocente do `V00`.
5. **Poses de movimento (`Salto`, `Aterrissagem`, `Sentado`, `Acenando`, `Coçando Barriga`):** refinadas para braços gordinhos articulados sem artefatos, patinhas dianteiras nítidas no `Sentado` e mão claramente sobreposta à barriga clara em `Coçando Barriga`.
6. **Legibilidade das pranchas:** corrigidas quebras de palavra em `v00_expressions_matrix.png` e rotulado explicitamente o canal alfa (`a=101`) da sombra do chão em `v00_palettes.png`.

### Ranking da Revisão Independente

1. **1º Lugar — `V00-B` (Restauração Técnica):** preserva **95,1%** dos pixels originais, corrige a mão esquerda defeituosa e o ruído de paleta sem alterar um único traço de personalidade do Sapinho original. Melhor equilíbrio entre nostalgia, fofura, limpeza técnica e contraste nos temas claro e escuro.
2. **2º Lugar (empate técnico) — `V00-E` (Original Expressivo):** mesma estrutura exata da `V00-B` com um toque discreto de vida nos olhos (`1px` catchlight centralizado + sombra de pálpebra `1px`) — excelente se você quiser um olhar um pouco mais vivo sem mudar nada no corpo.
3. **3º Lugar — `V00-D` (Original mais Arredondado):** opção muito fiel para quem quiser bochechas e barriga 1px mais fofinhas sem sair do modelo `V00`.
4. **4º Lugar — `V00-C` (Acabamento Artístico):** acabamento mais moderno de pixel art (selout + hue-shift), mas perde parte do charme clássico de contorno preto do original.
5. **Controle — `V00-A` (Original Restaurado):** fiel 100%, porém mantém a mão esquerda corrompida visível no Dashboard em `128px`.

---

## 8. Recomendação Técnica

Para maximizar fidelidade ao `V00` e facilitar animações futuras de alta expressividade (Fase Artística 3), a recomendação técnica principal é:

- **Adotar `V00-B` como base canônica do corpo e paleta (13 cores puras)**, por entregar o `V00` exato sem o defeito da mão esquerda;
- **Opcionalmente combinar com o toque facial de `V00-E`** (brilho `1×1` centralizado nos olhos apenas nos estados acordados/positivos, mantendo o corpo `100% V00-B` e mantendo o blush apenas situacional).

Essa decisão é **100% sua**: `V00-A`, `V00-B`, `V00-C`, `V00-D`, `V00-E` ou qualquer combinação entre elas estão prontas em arquivos `.ase` editáveis para seguir para a Fase Artística 3 após a sua aprovação.
