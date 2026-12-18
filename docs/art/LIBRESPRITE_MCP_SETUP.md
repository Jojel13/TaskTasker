# Configuração Local e Gratuita do LibreSprite + LibreSprite MCP

Este documento descreve como instalar, configurar e validar localmente o **LibreSprite** e o servidor **LibreSprite MCP** (transporte `stdio`, 100% gratuito, offline e sem APIs pagas) no Windows para o desenvolvimento artístico do TaskTasker (**Sapinho V00-B Oficial** — `schemaVersion: 2`, 51 estados, 287 tiles únicos).

---

## 1. Versões e Origens Fixadas

| Componente | Origem Oficial | Versão / Commit Fixado | Licença |
| :--- | :--- | :--- | :--- |
| **LibreSprite** | `https://github.com/LibreSprite/LibreSprite` | `v1.3` (`libresprite-v1.3-windows-x86_64.zip`, SHA-256 `8408D2F962121948E9FBEE053756B5E1E7E88D6D645120574D13FCA66D475874`) | GPL-2.0 |
| **libresprite-mcp** | `https://github.com/vchopDev/libresprite-mcp` | `0.1.0`, commit `a22b9642a3d1076484b05dd1619a6775446b9e0a` | 0BSD |
| **MCP SDK Python** | PyPI (`mcp`) | `2.3.0` (`mcp>=2.0.0`) | MIT |
| **Pillow** | PyPI (`Pillow`) | `13.0.0` | MIT-CMU |
| **Python** | Local Windows x64 | `3.10+` (validado em `3.15.2`) | PSF |

> **Requisito financeiro:** solução 100% local e gratuita. Nenhum serviço pago (PixelLab, Retro Diffusion, Aseprite pago) é utilizado ou exigido.

---

## 2. Instalação Isolada no Windows (fora do repositório)

Nunca versione binários do LibreSprite nem ambientes virtuais `.venv` dentro do repositório Git. Instale em um diretório local do usuário (ex.: `%USERPROFILE%\.local\tools\`):

```powershell
# 1. Criar pasta de ferramentas locais
$toolsRoot = "$env:USERPROFILE\.local\tools"
New-Item -ItemType Directory -Force -Path $toolsRoot | Out-Null

# 2. Baixar e extrair LibreSprite v1.3 oficial (Windows x86_64)
$zipPath = "$toolsRoot\libresprite-v1.3-windows-x86_64.zip"
Invoke-WebRequest -Uri "https://github.com/LibreSprite/LibreSprite/releases/download/v1.3/libresprite-v1.3-windows-x86_64.zip" -OutFile $zipPath
Expand-Archive -Path $zipPath -DestinationPath "$toolsRoot\libresprite-v1.3" -Force

# 3. Clonar libresprite-mcp no commit fixado e criar venv isolado
git clone https://github.com/vchopDev/libresprite-mcp.git "$toolsRoot\libresprite-mcp"
git -C "$toolsRoot\libresprite-mcp" checkout a22b9642a3d1076484b05dd1619a6775446b9e0a

python -m venv "$toolsRoot\libresprite-mcp\.venv"
& "$toolsRoot\libresprite-mcp\.venv\Scripts\python.exe" -m pip install --upgrade pip
& "$toolsRoot\libresprite-mcp\.venv\Scripts\python.exe" -m pip install --pre -e "$toolsRoot\libresprite-mcp[dev]" Pillow
New-Item -ItemType Directory -Force -Path "$toolsRoot\libresprite-mcp\.libresprite-appdata" | Out-Null
```

> **Nota sobre `pytest` upstream:** o repositório upstream contém dois arquivos `test_animation.py` (`tests/test_animation.py` e `tests/integration/test_animation.py`). Para rodar a suíte upstream com `pytest 9+`, execute a partir da raiz de `libresprite-mcp` usando `--import-mode=importlib`.

---

## 3. Configuração no Antigravity (transporte local `stdio`)

O Antigravity lê a configuração global em `~/.gemini/config/mcp_config.json`. Utilize o template portátil [`tools/pixel_art/mcp_config.example.json`](../../tools/pixel_art/mcp_config.example.json), substituindo os placeholders pelos caminhos reais da sua máquina:

```json
{
  "mcpServers": {
    "libresprite": {
      "command": "<PATH_TO_LIBRESPRITE_MCP_VENV>/Scripts/libresprite-mcp.exe",
      "args": [],
      "env": {
        "LIBRESPRITE_BIN": "<PATH_TO_LIBRESPRITE_V1_3>/libresprite.exe",
        "APPDATA": "<PATH_TO_LIBRESPRITE_MCP_APPDATA>",
        "LOCALAPPDATA": "<PATH_TO_LIBRESPRITE_MCP_APPDATA>"
      }
    }
  }
}
```

### Ativação / Recarregamento no Antigravity
Após salvar `~/.gemini/config/mcp_config.json`, abra o menu **Additional Options (`...`) → MCP Servers** no Antigravity e clique em **Refresh / Reload** (ou reinicie a sessão) para que as 7 ferramentas do servidor `libresprite` fiquem disponíveis ao agente. O servidor executa exclusivamente sobre `stdio` local (sem abrir portas de rede).

---

## 4. Reutilização no Codex (sem duplicar instalação)

Caso utilize o **Codex** (`~/.codex/config.toml`), reutilize exatamente o mesmo `.venv` e o mesmo binário `libresprite.exe` adicionando o bloco abaixo ao `~/.codex/config.toml`:

```toml
[mcp_servers.libresprite]
command = "<PATH_TO_LIBRESPRITE_MCP_VENV>/Scripts/libresprite-mcp.exe"
args = []

[mcp_servers.libresprite.env]
LIBRESPRITE_BIN = "<PATH_TO_LIBRESPRITE_V1_3>/libresprite.exe"
APPDATA = "<PATH_TO_LIBRESPRITE_MCP_APPDATA>"
LOCALAPPDATA = "<PATH_TO_LIBRESPRITE_MCP_APPDATA>"
```

---

## 5. Matriz de Capacidades Validadas (LibreSprite v1.3 + MCP + CLI)

Todas as capacidades abaixo foram testadas em arquivos temporários via protocolo MCP `stdio` (`2025-11-25`) e CLI headless:

| Capacidade | Camada | Classificação | Observações Técnicas |
| :--- | :--- | :--- | :--- |
| `create_sprite` (`.ase` / `.png`) | MCP (`libresprite-mcp`) | **Disponível e validada** | Gera PNG semente e salva via `doc.sprite.saveAs()` |
| `resize_canvas` | MCP (`libresprite-mcp`) | **Disponível e validada** | Redimensiona canvas in-place via `doc.sprite.resize()` |
| `export_png` | MCP (`libresprite-mcp`) | **Disponível e validada** | Executa `libresprite -b <in> --save-as <out>` achatando camadas |
| `get_png_data(layer, frame)` | MCP (`libresprite-mcp`) | **Disponível e validada** | Retorna PNG base64 de qualquer camada/quadro existente |
| `get_pixel(x, y, layer, frame)` | MCP (`libresprite-mcp`) | **Disponível e validada** | Lê RGBA exato inclusive em `.ase` multicamadas/multiquadros |
| `set_pixel(x, y, r, g, b, a, layer, frame)` | MCP (`libresprite-mcp`) | **Disponível e validada** | Edita pixel preservando demais camadas, durações e frame tags |
| `set_pixels_bulk(data_b64, layer, frame)` | MCP (`libresprite-mcp`) | **Disponível e validada** | Grava buffer RGBA bruto de um cel específico |
| Criação de novos quadros (`addEmptyFrame`) | JS LibreSprite v1.3 | **Incompatível com v1.3** | `doc.sprite.addEmptyFrame === undefined` no v1.3 estável (apenas no fork experimental C9) |
| Criação de novas camadas (`newLayer`) | JS LibreSprite v1.3 | **Incompatível com v1.3** | `doc.sprite.newLayer === undefined` no v1.3 estável |
| Duração de quadro via JS (`setFrameDuration`) | JS LibreSprite v1.3 | **Incompatível com v1.3** | `doc.sprite.setFrameDuration === undefined` no v1.3 estável |
| Frame tags via JS (`addTag`) | JS LibreSprite v1.3 | **Incompatível com v1.3** | `doc.sprite.addTag === undefined` no v1.3 estável |
| Edição de paleta via MCP | MCP (`libresprite-mcp`) | **Não implementada** | Coberta pelo gerador `.ase` (`0x2019`) e `.gpl` em `tools/pixel_art/ase_builder.py` |
| Exportação de spritesheet + JSON + tags | LibreSprite CLI (`v1.3`) | **Disponível e validada** | `libresprite -b <in.ase> --sheet <out.png> --data <out.json> --list-layers --list-tags` |
| Exportação de GIF animado | LibreSprite CLI (`v1.3`) | **Disponível e validada** | `libresprite -b <in.ase> --save-as <out.gif>` |

### Estratégia Híbrida Adotada (Estável, sem compilar fork C++ experimental)
1. **`tools/pixel_art/ase_builder.py` (Python stdlib + Pillow):** cria arquivos `.ase` binários 100% compatíveis com a especificação Aseprite/LibreSprite (perfil sRGB `0x2007`, paleta `0x2019`, camadas nomeadas `0x2004`, frame tags `0x2018`, durações variáveis em ms por quadro e cels comprimidos `0x2005`).
2. **`libresprite-mcp` (MCP `stdio`):** inspeciona e edita pixels/cels diretamente em camadas e quadros específicos dos `.ase` gerados (`--verify-mcp`).
3. **`LibreSprite v1.3 CLI`:** compõe camadas e exporta spritesheets e metadados JSON (`export_assets.py`), com fallback determinístico em Python para ambientes sem LibreSprite (como GitHub Actions Linux).
