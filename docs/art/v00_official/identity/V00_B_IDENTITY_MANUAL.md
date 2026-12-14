# Manual Oficial de Identidade Visual — Sapinho `V00-B` (TaskTasker)

**Status:** Oficializado pelo usuário na Fase Artística 3  
**Design canônico:** `V00-B` (Restauração Técnica do Sapinho Original `V00`)  
**Complemento emocional aprovado:** Brilho especular `1×1` nas pupilas da `V00-E` (exclusivo em expressões positivas/ativas — nunca permanente no repouso neutro)  
**Controle histórico preservado:** `V00-A` e todos os arquivos originais em `art_source/mascot/legacy/`  
**Model sheet visual:** [v00_b_model_sheet.png](file:///c:/project/TaskTasker/docs/art/v00_official/identity/v00_b_model_sheet.png)  
**Comparação histórica restaurada:** [v00_b_vs_legacy_gif.png](file:///c:/project/TaskTasker/docs/art/v00_official/identity/v00_b_vs_legacy_gif.png)

---

## 1. Especificações Técnicas Canônicas

| Propriedade | Valor Oficial | Observação |
|---|---|---|
| **Resolução nativa** | `64 × 64 px` | Renderização obrigatória em nearest-neighbor (`FilterQuality.none`), zero interpolação ou anti-aliasing |
| **Área ocupada (neutro)** | `44 × 51 px` (`x=10..53`, `y=9..59`) | Razão largura/altura `0,863` (compacto, rechonchudo e carismático) |
| **Ponto de ancoragem** | `(32, 58)` | Centro horizontal da base de apoio |
| **Linha de chão (`GroundY`)** | `y = 58` | Pés apoiam até `y=56`; sombra translúcida ancora em `y=56..59` |
| **Eixo de simetria** | `x = 31.5` | Bilateralidade exata entre olho esq./dir., braço esq./dir. e pé esq./dir. |
| **Zona segura circular (Dashboard `128px`)** | Raio `≤ 29.4 px` a partir de `(32, 32)` | Evita recorte pela borda circular do `SapoMascotWidget` (`Padding(size * 0.04)`) |
| **Contorno oficial** | `1 px` contínuo `#000000` | Contraste garantido tanto nos temas claros quanto nos escuros |
| **Iluminação** | Topo-esquerda suave | Brilho `#BFEFA8` em pálpebras/ombros e `#C4F6AE` na parte superior da barriga |
| **Arquivo-fonte mestre** | [v00_b_canonical.ase](file:///c:/project/TaskTasker/art_source/mascot/v00_official/design/v00_b_canonical.ase) | Validado diretamente via LibreSprite MCP (`get_pixel`) |

---

## 2. Anatomia Estilizada e Proporções Obrigatórias

1. **Cabeça (`y=9..29`, `36×21 px` — 41% da altura):** larga, arredondada e com bochechas cheinhas (`x=14..49`), fundida suavemente ao tronco sem pescoço alongado.
2. **Olhos (`y=9..17`):** duas cúpulas proeminentes no topo da cabeça. Soquetes `6×6 px` (esquerdo `x=22..27`, direito `x=36..41`), esclera branca `#FFFFFF`, pupilas `3×4 px` `#000000` levemente convergentes para o centro (olhar simpático e acolhedor).
   - **Regra do brilho `V00-E`:** quando ativado em emoções positivas/curiosas/empolgadas, o catchlight `1×1` branco posiciona-se estritamente em `(26, 14)` e `(37, 14)` — cercado nos 4 lados cardeais por preto `#000000`, nunca se fundindo com a esclera.
3. **Boca (`y=22..24`, `x=27..36`):** sorriso discreto em `"v"` em `#000000` apoiado sobre o queixo/lábio pistache claro `#AEE993`.
4. **Barriga (`y=31..50`, `26 px` larg.):** volume oval generoso em `#AEE993` com brilho central `#C4F6AE`, sombra inferior `#588145` e o umbigo característico de `1 px` em `#112C05` na coordenada `(33, 43)`.
5. **Braços (`y=30..47`, `11 px` larg.):** curtos, gordinhos e arredondados, finalizando em 3 dedinhos simpáticos (mão esquerda restaurada simetricamente à mão direita limpa).
6. **Pés (`y=49..56`, `12×8 px` cada):** curtos, afastados na medida certa para estabilidade e com 3 dedos arredondados voltados para fora.

---

## 3. Limites Aceitáveis de Deformação em Animações

- **Squash (compressão / agachamento / aterrissagem):** redução máxima de `-3 px` na altura do tronco com expansão lateral controlada de `+1` a `+2 px`, preservando a silhueta reconhecível e o contorno contínuo de `1 px`.
- **Stretch (impulso / ápice de salto):** extensão vertical máxima de `+2 px` no tronco, nunca alongando a cabeça ou transformando o mascote em silhueta humanoide.
- **Altura máxima de salto no canvas `64×64`:** até `7 px` acima da linha de chão (`y=58`) para manter a cabeça dentro da zona segura circular do Dashboard.
- **Movimento obrigatório:** animações **devem** articular braços, pernas, cabeça, barriga, olhos e boca quadro a quadro — é proibido animar apenas transladando ou escalando o sprite inteiro.
- **Acessórios:** sempre em camada independente (`Accessory`), nunca fundidos permanentemente ao corpo.

---

## 4. Paleta Oficial `V00-B` (13 Cores Núcleo + Extensão Controlada ≤ 32 Cores)

Arquivos oficiais: [v00_b_official.gpl](file:///c:/project/TaskTasker/art_source/mascot/v00_official/palettes/v00_b_official.gpl) · [v00_b_official.json](file:///c:/project/TaskTasker/art_source/mascot/v00_official/palettes/v00_b_official.json) · [v00_b_extended.json](file:///c:/project/TaskTasker/art_source/mascot/v00_official/palettes/v00_b_extended.json)

| # | Nome | Hex | RGB565 (ESP32-S3) | Função |
|---:|---|---|---|---|
| 0 | `OutlineBlack` | `#000000` | `0x0000` | Contorno oficial 1px e pupilas |
| 1 | `NavelDeepGreen` | `#112C05` | `0x1160` | Umbigo `(33,43)` e detalhe profundo |
| 2 | `ShadeDeep` | `#3F6230` | `0x3B06` | Oclusão pescoço e pés |
| 3 | `ShadeMid` | `#436A31` | `0x4346` | Sombra interna dos braços |
| 4 | `ShadeSoft` | `#4A7636` | `0x4BA6` | Sombra suave nos dedos |
| 5 | `BellyShadow` | `#588145` | `0x5C08` | Base inferior da barriga |
| 6 | `SkinDark` | `#5F8D4A` | `0x5C69` | Sombra média pele e pés |
| 7 | `SkinBasePistachio` | `#7FB666` | `0x7DAC` | Verde pistache principal `V00` |
| 8 | `BellyPistachio` | `#AEE993` | `0xAF52` | Barriga e lábio inferior |
| 9 | `SkinHighlight` | `#BFEFA8` | `0xBF75` | Brilho superior pálpebras e ombros |
| 10 | `BellyHighlight` | `#C4F6AE` | `0xC7B5` | Brilho central da barriga |
| 11 | `ScleraWhite` | `#FFFFFF` | `0xFFFF` | Esclera e catchlight `V00-E` |
| 12 | `GroundShadow` | `#00000065` | `0x0000` (`a=101`) | Sombra oval translúcida no chão |

---

## 5. Recuperação das Animações Históricas (`saposapinho.gif`)

A auditoria binária direta em `art_source/mascot/legacy/saposapinho.gif` confirmou **15 quadros temporizados** compostos por **8 quadros únicos** (`U1..U8`), totalizando **`2.600 ms`** por ciclo:

- **Sequência original e durações (ms):** `U1(300) → U2(150) → U3(100) → U1(100) → U4(350) → U1(400) → U5(200) → U1(100) → U6(150) → U7(100) → U6(100) → U7(100) → U6(150) → U1(100) → U8(200)`.
- **Movimentos originais recuperados:** piscada suave em 3 estágios (`U1→U2→U3`), sorriso aberto com língua rosa (`U4`), dois agachamentos (`U5`, `U8`) e ciclo alternado de coçar a barriga (`U6↔U7`).
- **Restauração técnica aplicada:** espelhamento limpo da mão direita sobre a mão esquerda corrompida em `U1, U2, U3, U4, U5, U8`, remoção do pixel branco preso na dobra do braço em `U6` e `U7`, consolidação das 3 cores de ruído e preservação integral do timing original em [legacy_gif_restored.ase](file:///c:/project/TaskTasker/art_source/mascot/v00_official/historical_restored/legacy_gif_restored.ase) e [h01_legacy_restored_4x.gif](file:///c:/project/TaskTasker/docs/art/v00_official/previews/h01_legacy_restored_4x.gif).
