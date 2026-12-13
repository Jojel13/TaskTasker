---
name: tasktasker-pixel-art
description: Pipeline local e gratuito de pixel art do TaskTasker com LibreSprite v1.3, libresprite-mcp, exportacao de spritesheets/atlas JSON e validacao automatizada do mascote Sapinho e efeitos visuais. Use sempre que criar, editar, animar, exportar ou validar sprites, paletas, animacoes ou widgets de pixel art no TaskTasker.
---

# TaskTasker Pixel Art & Mascot Pipeline

Siga este fluxo reproduzível sempre que modificar o mascote **Sapinho** ou qualquer recurso de pixel art do TaskTasker:

## 1. Regras Obrigatórias de Direção de Arte e Identidade

- **Preservar a identidade do Sapinho:** sapo verde bípede e rechonchudo (`64x64` nativo), olhos grandes arredondados em relevo no topo da cabeça com catchlight de `1px`, sorriso `"v"` (ou boca aberta alegre com língua rosa), barriga oval verde-limão clara com umbigo de `1px`, mãos e pés de 3 dedos arredondados e sombra oval escalonada.
- **Qualidade de pixel art:** utilizar **contorno seletivo colorido** (`#12241A` / `#1B3626` / `#264B34`, nunca `#000000` uniforme), rampas com **hue shifting** (luz quente topo-esquerda → sombra fria esmeralda/teal), `FilterQuality.none` (nearest-neighbor) e zero anti-aliasing ou borrões.
- **Compatibilidade futura ESP32-S3 / LVGL:** manter paleta enxuta (<= 32 cores com códigos `RGB565` em `sapo_palette.json`), resolução nativa `64x64` para o mascote e `16x16` para microefeitos (`pixel_heart`, `pixel_star`, `pixel_zzz`, `pixel_flame`).

## 2. Estrutura de Diretórios (Fonte vs Runtime)

- `art_source/mascot/sapo_mascot.ase` e `art_source/effects/*.ase`: arquivos-fonte editáveis multicamadas (`.ase`), **não** empacotados no APK.
- `art_source/mascot/legacy/`: preservação histórica dos quadros originais.
- `art_source/palettes/`: paleta mestre em `.gpl` (LibreSprite/GIMP) e `.json` (com `RGB565`).
- `assets/pixel_art/mascot/` e `assets/pixel_art/effects/`: spritesheets PNG e metadados `mascot_atlas.json` / `effects_atlas.json` consumidos em runtime pelo Flutter.
- `tools/pixel_art/`: scripts portáteis sem caminhos pessoais absolutos.
- `docs/art/previews/`: folhas de contato, comparativos Antes × Depois, matriz dos 12 temas e GIFs animados.

## 3. Fluxo Operacional (18 Etapas Condensadas)

1. **Editar ou gerar fontes `.ase`:**
   - Para edições pontuais de pixels/cels em camadas ou quadros específicos de um `.ase` existente, utilize as ferramentas do servidor MCP `libresprite` (`get_pixel`, `set_pixel`, `set_pixels_bulk`, `get_png_data`, `resize_canvas`, `export_png`).
   - Lembre-se de que o LibreSprite `v1.3` oficial **não** expõe `newLayer`, `addEmptyFrame`, `setFrameDuration` nem `addTag` no motor JS headless; portanto, para adicionar/reorganizar camadas, quadros, durações variáveis ou tags, atualize `tools/pixel_art/generate_mascot_art.py` (que utiliza `tools/pixel_art/ase_builder.py`) e execute:
     ```powershell
     python tools/pixel_art/generate_mascot_art.py --verify-mcp
     ```
2. **Exportar spritesheets de produção e prévias visuais:**
   ```powershell
   python tools/pixel_art/export/export_assets.py
   ```
   O exportador utiliza automaticamente o `LibreSprite CLI` (`LIBRESPRITE_BIN` ou `libresprite` no `PATH`) para compor camadas e exportar spritesheets, com fallback determinístico em Python/Pillow para ambientes de CI sem LibreSprite instalado.
3. **Inspeção visual obrigatória:**
   - Abra e inspecione visualmente os PNGs gerados em `docs/art/previews/` (`before_vs_after_1x_8x.png`, `expressions_comparison.png`, `contact_sheet_all_frames.png`, `themes_12_legibility.png`, `effects_showcase.png`) antes de aprovar qualquer mudança.
4. **Validação automatizada e testes Flutter:**
   ```powershell
   python tools/pixel_art/validation/validate_assets.py
   flutter analyze
   flutter test
   ```
