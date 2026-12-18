---
name: tasktasker-pixel-art
description: Pipeline local e gratuito de pixel art do TaskTasker com LibreSprite v1.3, libresprite-mcp, exportacao de spritesheets/atlas JSON e validacao automatizada do mascote Sapinho e efeitos visuais. Use sempre que criar, editar, animar, exportar ou validar sprites, paletas, animacoes ou widgets de pixel art no TaskTasker.
---

# TaskTasker Pixel Art & Mascot Pipeline (V00-B Oficial)

Siga este fluxo reproduzível sempre que modificar o mascote **Sapinho V00-B** ou qualquer recurso de pixel art do TaskTasker:

## 1. Regras Obrigatórias de Direção de Arte e Identidade (V00-B)

- **Identidade oficial aprovada (`V00-B`):** restauração técnica fiel do Sapinho original (`V00-A` / `saposapinho.gif`), compacto e rechonchudo (`64×64` nativo, área ocupada ~`45×51` px, âncora `32, 58`, linha de chão `groundY = 58`). **Não** redesenhar o personagem usando o conceito v1.1 rejeitado.
- **Qualidade de pixel art:** preservar o **contorno preto nítido `#000000`** característico da V00-B original, brilho sutil nos olhos da V00-E em estados emocionais específicos, `FilterQuality.none` (nearest-neighbor), escala inteira (`2.0×` = `128px` no Dashboard/Level-Up, `1.0×` = `64px` no Foco/Resumo Semanal) e zero anti-aliasing ou borrões.
- **Catálogo runtime:** **51 estados oficiais** (`41` animações A–F + `10` transições T01–T10), `445` slots lógicos deduplicados via SHA-256 em `287` tiles únicos (`1024×1152` RGBA, `4,50 MiB` decodificado, `97,5 KiB` PNG). Regra obrigatória: estados `temporary` e `transition` DEVEM ter `loop = false`.
- **Compatibilidade futura ESP32-S3 / LVGL:** paleta enxuta com tabela `RGB565` em `sapo_palette.json`, resolução nativa `64×64` para o mascote e `16×16` para microefeitos (`pixel_heart`, `pixel_star`, `pixel_zzz`, `pixel_flame`).

## 2. Estrutura de Diretórios (Fonte vs Runtime)

- `art_source/mascot/v00_official/`: fontes editáveis da V00-B (51 `.ase` individuais, acessório/efeito, `_manifest_*.json`). **Não** empacotadas no APK.
- `art_source/mascot/sapo_mascot.ase` e `art_source/effects/*.ase`: arquivos-fonte mestres multicamadas (`.ase`).
- `art_source/mascot/legacy/`: preservação histórica dos 11 PNGs originais, `saposapinho.gif` e arquivo `sapo_mascot_v1_1_archive.ase`.
- `art_source/palettes/`: paleta oficial em `.gpl` e `.json` (com `RGB565`).
- `assets/pixel_art/mascot/` e `assets/pixel_art/effects/`: spritesheets PNG e metadados `mascot_atlas.json` (`schemaVersion: 2`) / `effects_atlas.json` consumidos em runtime pelo Flutter.
- `tools/pixel_art/v00_official/`: scripts oficiais da V00-B (sem caminhos pessoais absolutos).
- `docs/art/v00_official/`: manual de identidade, catálogo oficial e laboratório HTML/homologação Flutter.

## 3. Fluxo Operacional Oficial (V00-B)

1. **Editar pixels/cels pontuais:** utilize as ferramentas do servidor MCP `libresprite` (`get_pixel`, `set_pixel`, `set_pixels_bulk`, `get_png_data`, `resize_canvas`, `export_png`).
2. **Exportar atlas runtime deduplicado (`schemaVersion: 2`):**
   ```powershell
   & "$env:USERPROFILE\.local\tools\libresprite-mcp\.venv\Scripts\python.exe" tools/pixel_art/v00_official/export_runtime_v00b.py
   ```
3. **Validação automatizada e testes Flutter:**
   ```powershell
   & "$env:USERPROFILE\.local\tools\libresprite-mcp\.venv\Scripts\python.exe" tools/pixel_art/validation/validate_assets.py
   flutter analyze
   flutter test
   ```
   > `validate_assets.py` roda sem LibreSprite instalado no CI Linux e garante `schemaVersion >= 2`, `>= 51` estados, `loop=false` para categorias `temporary`/`transition` e ausência de caminhos pessoais absolutos (`C:\Users\...`).
