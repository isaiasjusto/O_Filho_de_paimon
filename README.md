# O Filho de Paimon

Protótipo jogável da versão 0.1, desenvolvido em Godot 4/GDScript.

## Executar

Abra `project.godot` no Godot 4.7 ou execute:

```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path .
```

## Controles

- Enter/Espaço: avançar menus e diálogos.
- Clique esquerdo: selecionar unidade e ordenar ações.
- M: modo de movimento.
- A: modo de ataque.
- C: ativar Convergência de Paimon.
- D: defender.
- Esc: voltar ao título durante o combate.

## Estrutura

- `src/main.gd`: fluxo de prólogo e batalha protótipo.
- `src/core/game_state.gd`: estado persistente mínimo.
- `docs/`: documentos persistentes de direção e arquitetura.
- `tests/`: testes de inicialização.
