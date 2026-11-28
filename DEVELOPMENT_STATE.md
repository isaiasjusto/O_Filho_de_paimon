# Estado do desenvolvimento

## 28/11/2026 — Laboratório artístico e casa modelo

- **Etapa** · Auditoria concluída. O trabalho está na validação de uma casa, do terreno costeiro, dos materiais, do personagem e da câmera. A rua com três imóveis, as novas rotinas, o interior definitivo e o polimento da região pertencem às próximas etapas.
- **Objetivo** · Estabelecer um padrão de produção HD-2D que tenha evidência em Blender e Godot e possa ser aprovado antes de ser multiplicado.
- **Proteção** · Branch `art-rework-hd2d`, base `b597c40`, com alterações locais preexistentes preservadas. O laboratório usa `art_lab/`. A campanha, o combate e o salvamento não fazem parte deste recorte.
- **Ferramentas** · Blender portátil 4.5.0 e Godot 4.7.2. Forward+ já executou via Vulkan na GeForce RTX 5060. A máquina apresentou cerca de 15,4 GiB de RAM e 57,6 GiB livres no início da sessão. ImageGen integrado produziu os materiais pintados. Krita, GIMP, LibreSprite, Aseprite, FFmpeg e Python de sistema não foram localizados no PATH. O Blender fornece Python.
- **Recursos** · Base de Daniel Andersson e AnyRPG, mobília de System G6, plantas de Yughues, árvore de MockingLaugh e pavimento Poly Haven, todos CC0. O sprite de teste de Vircon32 está sob CC BY 4.0. Fontes baixadas em `build/art-lab/source/` e receita em `tools/prepare_art_lab.py`.
- **Implementado** · `Laboratorio HD-2D.cmd` carrega os GLBs da casa e do interior de teste. F2 alterna perspectiva e luz da tarde com ortográfica e céu mais frio. As duas versões foram fotografadas. O percurso gravado usa deslocamento e interação reais, entra no interior e retorna ao exterior.
- **Última verificação** · Godot Forward+ e Compatibility rodaram na RTX 5060. A gravação tem 224 quadros a 24 FPS e registrou `ART_ROUND_TRIP_OK`. Capturas, render do Blender e medição em [prova-arte-blender.md](docs/prova-arte-blender.md).
- **Ponto de retomada** · Abrir `build/art-lab/coastal_exterior.blend` e compor manualmente o pátio com peças licenciadas de comércio e de orla. Corrigir a escala da cantaria e o recuo das aberturas. Fotografar novamente com a câmera em perspectiva. A casa ainda não estabelece o padrão necessário para multiplicar o kit. O personagem usa sprite de avaliação e o interior de laboratório permanece fora da campanha.
