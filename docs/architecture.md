# Arquitetura técnica

Godot 4, GDScript e scenes modulares. `main.tscn` carrega o fluxo visual protótipo em `src/main.gd`. `GameState` autoload concentra estado global mínimo.

Estrutura planejada:
- `src/core`: estados e serviços compartilhados.
- `src/combat`: unidades, turnos e habilidades.
- `src/maps`: mapas e projeções.
- `src/dialogue`: dados e interface narrativa.
- `src/ui`: interfaces reutilizáveis.
- `src/art`: recursos visuais originais/licenciados.
- `docs`: documentação persistente.
- `tests`: testes de projeto.
