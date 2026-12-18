# Pipeline Reutilizável de Pixel Art — TaskTasker (V00-B Oficial)

Este pipeline separa **arquivos-fonte editáveis** (fora do APK) dos **assets otimizados de runtime** (empacotados no Flutter), garantindo reprodutibilidade em qualquer máquina e validação automática no CI sem exigir o editor instalado no runner Linux.

> **Versão vigente:** **Sapinho V00-B Oficial** — `schemaVersion: 2`, `51` estados (`41` animações A–F + `10` transições T01–T10), `445` slots lógicos deduplicados via SHA-256 em `287` tiles únicos (`1024×1152` RGBA, `4,50 MiB` decodificado, `97,5 KiB` PNG), contorno original `#000000`, `FilterQuality.none`, escala inteira (`2.0×` / `1.0×`). O exportador ativo é `tools/pixel_art/v00_official/export_runtime_v00b.py`. Os arquivos v1.1 estão arquivados em `art_source/mascot/legacy/sapo_mascot_v1_1_archive.ase`.

---

## 1. Organização de Diretórios

```text
art_source/                        # Fontes editáveis (NÃO empacotadas no APK)
  mascot/
    legacy/                        # Preservação histórica dos 11 PNGs + GIF originais
    sapo_mascot.ase                # Master 64x64: 5 camadas, 40 quadros, 10 tags
  effects/
    pixel_heart.ase                # Master 16x16: 2 camadas, 3 quadros
    pixel_star.ase                 # Master 16x16: 2 camadas, 4 quadros
    pixel_zzz.ase                  # Master 16x16: 1 camada, 3 quadros
    pixel_flame.ase                # Master 16x16: 1 camada, 3 quadros
  palettes/
    sapo_mascot.gpl                # Paleta GIMP/LibreSprite
    sapo_mascot.json               # Paleta portátil + tabela RGB565 (ESP32-S3)

assets/pixel_art/                  # Assets de RUNTIME empacotados via pubspec.yaml
  mascot/
    spritesheets/
      sapo_mascot_sheet.png        # 512x320 RGBA (8x5 quadros de 64x64, ~18.6 KB)
    animations/
      mascot_atlas.json            # Metadados: retângulos, durações (ms), prioridades, cooldowns
    palettes/
      sapo_palette.json            # Paleta de referência + RGB565
  effects/
    pixel_heart_sheet.png          # 48x16 RGBA (3x1 quadros de 16x16)
    pixel_star_sheet.png           # 64x16 RGBA (4x1 quadros de 16x16)
    pixel_zzz_sheet.png            # 48x16 RGBA (3x1 quadros de 16x16)
    pixel_flame_sheet.png          # 48x16 RGBA (3x1 quadros de 16x16)
    effects_atlas.json             # Metadados dos 4 efeitos 16x16

tools/pixel_art/                   # Scripts portáteis (sem caminhos pessoais absolutos)
  ase_builder.py                   # Escritor/leitor .ase binário + exportador .gpl/.json
  generate_mascot_art.py           # Constrói fontes .ase e valida via LibreSprite MCP
  mcp_config.example.json          # Template portátil para Antigravity
  export/export_assets.py          # Exporta spritesheets runtime, atlas JSON, folhas de contato e GIFs
  validation/validate_assets.py    # Validador determinístico (roda local e no CI Linux sem LibreSprite)

docs/art/                          # Documentação e evidências visuais
  LIBRESPRITE_MCP_SETUP.md
  PIXEL_ART_PIPELINE.md
  MASCOT_DESIGN.md
  ANIMATION_CATALOG.md
  previews/                        # Antes x Depois, 12 temas, folha de contato, GIFs animados
```

---

## 2. Fluxo para Criar ou Editar Animações

1. **Preservar o original:** nunca sobrescreva `art_source/mascot/legacy/`.
2. **Gerar ou editar os `.ase`:**
   - Para ajustes de pixels em camadas/quadros existentes, utilize o **LibreSprite GUI** ou as ferramentas do **LibreSprite MCP** (`get_pixel`, `set_pixel`, `set_pixels_bulk`, `get_png_data`).
   - Para novas animações, tags ou ajustes estruturais, atualize `tools/pixel_art/generate_mascot_art.py` e execute:
     ```powershell
     python tools/pixel_art/generate_mascot_art.py --verify-mcp
     ```
3. **Exportar runtime + prévias visuais:**
   ```powershell
   python tools/pixel_art/export/export_assets.py
   ```
4. **Inspeção visual obrigatória:** abra os arquivos em `docs/art/previews/` (`before_vs_after_1x_8x.png`, `expressions_comparison.png`, `contact_sheet_all_frames.png`, `themes_12_legibility.png`, `effects_showcase.png`) e verifique silhueta, alinhamento, contraste nos 12 temas e ausência de pixels isolados.
5. **Validação automatizada (local e CI):**
   ```powershell
   python tools/pixel_art/validation/validate_assets.py
   flutter analyze
   flutter test
   ```

---

## 3. Integração no Flutter e Desempenho

- **Renderização:** `CustomPaint` (`PixelRegionPainter`) + `RepaintBoundary` + `FilterQuality.none` (`isAntiAlias = false`), decodificando cada spritesheet **uma única vez** em `MascotAssetCache`.
- **Ciclo de vida e bateria:** `SapoMascotWidget` e `PixelEffectSprite` pausam timers automaticamente quando `AppLifecycleState != resumed`, quando a rota está encoberta (`TickerMode.valuesOf(context).enabled == false`), ou quando `MediaQuery.maybeDisableAnimationsOf(context)` / `mascotReduceMotionProvider` está ativo.
- **Isolamento de regras de negócio:** a máquina de estados (`MascotStateMachine`) é estritamente somente leitura — observa `recentXpEventsProvider` e `userProfileProvider` sem jamais escrever no Isar ou alterar tarefas/alarmes/XP.

---

## 4. Reutilização Futura em Hardware (ESP32-S3 / LVGL)

Sem adicionar complexidade à versão Flutter, o pipeline já mantém compatibilidade futura para um dispositivo físico ESP32-S3 (`240x320` RGB565):
- Resolução nativa `64x64` (ocupa ~26% da largura de `240px`; `8 KB` por quadro bruto `RGB565`).
- Paleta enxuta (`28` entradas) com conversão `RGB565` (`0xXXXX`) pré-calculada em `sapo_palette.json`.
- Metadados de âncora (`32, 55`), durações individuais por quadro (`durationMs`), loops e prioridades serializados em `mascot_atlas.json`.
