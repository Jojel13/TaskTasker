> **Nota Histórica (Arquivado):** Este documento descreve a proposta intermediária v1.1 (contorno colorido `#1B3626`, 40 quadros), **rejeitada** em favor da restauração fiel do **Sapinho V00-B Oficial** (contorno `#000000`, 51 estados, 287 tiles únicos deduplicados). Consulte o manual vigente em [`v00_official/`](v00_official/) e `PIXEL_ART_PIPELINE.md`.

# Design do Mascote "Sapinho" — Direção de Arte e Evolução Visual (v1.1 Arquivada)

## 1. Preservação de Identidade

O mascote **Sapinho** foi evoluído **sem substituir sua espécie ou personalidade original**:
- **Silhueta preservada:** sapo verde bípede e rechonchudo de frente, cabeça larga com dois bulbos oculares arredondados no topo, sorriso `"v"` amigável (abrindo em boca curva alegre com língua rosa em momentos felizes), barriga oval ampla em verde-limão claro com umbigo de `1px`, braços orgânicos saindo suavemente abaixo do queixo, mãos e pés anfíbios de 3 dedos e sombra oval de contato no chão.
- **Defeitos diagnosticados na versão original (`art_source/mascot/legacy/`):**
  1. **Duplicação de frames:** de 11 arquivos `sapo_frame_1..11.png`, 7 eram cópias binárias idênticas (apenas 4 imagens únicas reais).
  2. **Artefato de recorte:** pixel branco opaco (`#FFFFFF`) preso dentro da curva do braço nos quadros `5, 7, 8, 9` (o gesto original de coçar a barriga herdado de `saposapinho.gif`).
  3. **Renderização borrada e fantasma:** ausência de `FilterQuality.none` (bilinear blur), `AnimatedSwitcher` com `FadeTransition` de `150ms` borrando contornos entre frames, e `Timer.periodic` rodando indefinidamente em segundo plano.
  4. **Paleta sem rampa:** 21 cores desorganizadas, contorno preto puro `#000000` (325 px), olhos estáticos sem brilho especular (*catchlight*) e mãos assimétricas.

---

## 2. Estudo de Resolução (Por que `64×64` nativo?)

| Resolução | Avaliação para o TaskTasker | Decisão |
| :--- | :--- | :--- |
| `16×16` / `24×24` | Perde o umbigo, os 3 dedos, a meia-pálpebra e o gesto de coçar a barriga | Descartada para o mascote (usada `16×16` apenas nos microefeitos) |
| `32×32` / `48×48` | Reduz legibilidade das expressões faciais e da faixa Hachimaki no modo Foco | Descartada |
| **`64×64`** | **Preserva 100% das proporções originais; escala inteira limpa `1x=64px`, `2x=128px`; spritesheet completo de 40 quadros ocupa apenas ~18.6 KB; compatível com ESP32-S3 (`240×320`, 8 KB/quadro em RGB565)** | **Escolhida** |
| `96×96` / `128×128` | Aumenta memória de textura em 2.25×–4× e tende ao aspecto ilustrativo em vez de pixel art indie | Descartada |

---

## 3. Paleta Curada com Hue Shifting (28 entradas — RGB565 Ready)

Fonte editável em [`art_source/palettes/sapo_mascot.gpl`](../../art_source/palettes/sapo_mascot.gpl) e [`assets/pixel_art/mascot/palettes/sapo_palette.json`](../../assets/pixel_art/mascot/palettes/sapo_palette.json).

- **Contornos equilibrados (substituindo `#000000`):** `#12241A` (pupilas, solas e âncora inferior), `#1B3626` (contorno externo principal equilibrado para temas claros e escuros) e `#2C543A` (vincos internos suaves).
- **Rampa de pele (luz quente topo-esquerda → sombra fria esmeralda/teal):** `#BCF5A0` → `#96DC7A` → `#74B95E` → `#52924B` (também usado como leve rim de rebote na borda direita para impedir fusão com fundos `#000000`) → `#3A6E3E`.
- **Rampa da barriga (iluminação direcional sem *pillow shading* concêntrico):** `#E0FFCC` → `#C4F6AC` → `#9CD888`.
- **Expressões e acessórios:** olhos `#F7FFF5` / `#CFE6D0` + *catchlight* `#FFFFFF`; boca `#761C2A` / `#D94152` / língua `#FF8A9A`; bochecha `#FF94A1`; faixa Foco `#82D6FF` / `#2694F6` / `#12488A`; brilho dourado `#FFF5AA` / `#FFD43B` / `#A46610`.
- **Sombra de contato:** elipse única limpa `rgba(14, 24, 20, 78)` evitando manchas borradas sobre `Minimal Light` e `Solarized Ochre`.

---

## 4. Refinamentos da Revisão Visual (Iteração 1 → Iteração 2)

A revisão visual independente das folhas de contato apontou 12 melhorias aplicadas integralmente na Iteração 2:
1. Reconexão orgânica dos ombros ao pescoço, mãos de 3 dedos e pés anfíbios arredondados.
2. Braços erguidos (`pet`, `task_complete`, `celebrate`) ancorados diretamente aos ombros superiores.
3. Barriga ampliada em direção ao queixo com sombreamento direcional único.
4. Pupilas centralizadas no `idle` (contato visual amigável) tornando `curious_look` esquerda/direita claramente distintos em `1x`.
5. Meia-pálpebra natural no `blink` mantendo a pupila visível sob a pálpebra superior e arcos `5px` no `sleep`.
6. Sorriso mais acolhedor, boca aberta curva em `"U"` e preservação do vale entre os olhos durante o *squash*.
7. Braço curvado orgânico em `curious_scratch` (sem barra em `"L"` e sem pixel branco preso).
8. Faixa **Hachimaki** do modo Foco abraçando a testa com emblema dourado e fitas diagonais contornadas (zero sobra flutuante).
9. Remoção de brilhos `+` sem contorno sobre a testa (delegados ao sprite `pixel_star` contornado).
10. Legibilidade validada nos **12 temas `AppThemeData`** (incluindo `Matrix Terminal`, `Slate Monochrome`, `Garden Zen`, `Minimal Light` e `Solarized Ochre`).
11. Polimento completo dos 4 microefeitos `16×16` (`pixel_heart`, `pixel_star`, `pixel_zzz`, `pixel_flame`).
12. Correção de acentuação/glifo nos cabeçalhos das pranchas de prévia.

---

## 5. Prévias Visuais de Referência

- Comparação Antes × Depois (`1x`, `4x` e `8x`): [`previews/before_vs_after_1x_8x.png`](previews/before_vs_after_1x_8x.png)
- Catálogo de Expressões (`4x`): [`previews/expressions_comparison.png`](previews/expressions_comparison.png)
- Legibilidade nos 12 Temas `AppThemeData`: [`previews/themes_12_legibility.png`](previews/themes_12_legibility.png)
- Comparação de Paletas + RGB565: [`previews/palette_comparison.png`](previews/palette_comparison.png)
- Folha de Contato Completa (40 quadros): [`previews/contact_sheet_all_frames.png`](previews/contact_sheet_all_frames.png)
- Microefeitos `16×16`: [`previews/effects_showcase.png`](previews/effects_showcase.png)
