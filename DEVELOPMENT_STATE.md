# Estado do desenvolvimento

## 28/11/2026 — Arquivamento do projeto Godot

O desenvolvimento principal passou para a pasta irmã `O_Filho_de_Paimon_Unreal`. A última revisão jogável do Godot, as cenas editáveis do Blender, as fontes redistribuíveis, os conceitos, a documentação e as gravações de referência ficam preservados nesta branch. A branch `master` conserva o histórico da versão de campanha. [Arquivo de produção](art_lab/archive/README.md) · [Registro de testes](docs/test_log.md)

## 28/11/2026 — Casa da Maré, segundo passe

- **Etapa** · Laboratório artístico e casa modelo. Trabalho local sobre `art-rework-hd2d`, a partir de `381f703`. A referência para esta passagem é a ilustração original da Casa da Maré, complementada pelas referências HD-2D.
- **Implementado** · Portal gótico com aduelas, frontão e lanternas, volume superior em balanço com travamento e janelas âmbar, toldo sobre balcão de mercado, terreno com caminhos de bordas irregulares, rochas e vegetação em grupos, cais transitável com rampas e cordas. O mar usa ondas animadas e uma máscara de profundidade para variar a cor e a espuma junto à orla. A taverna ganhou uma área de serviço visível, tapetes, janelas e pontos de luz. Rávio tem um sprite original de quatro vistas e seis poses de marcha por direção.
- **Entrada** · Abra `Laboratorio HD-2D.cmd`. WASD ou setas para andar, Shift para correr, E na porta, F2 para alternar câmera e luz, F3 para a vista baixa da orla.
- **Evidências** · Capturas, gravação, materiais e instruções de reprodução em [prova-arte-blender.md](docs/prova-arte-blender.md).
- **Retomada** · Esculpir a próxima versão do rochedo ao redor da casa como uma formação contínua, com muro baixo e degraus de pedra ligando pátio e cais. O modelo da orla ainda tem contornos arredondados, uma margem regular e folhagem rala ante o conceito. Revisar também a amplitude da passada de Rávio e desenhar poses próprias para corrida. A rua demonstrativa e a campanha seguem fora deste passe. Aprovação artística pendente.

## 28/11/2026 — Laboratório artístico e casa modelo

- **Etapa** · Auditoria concluída. O trabalho está na validação de uma casa, do terreno costeiro, dos materiais, do personagem e da câmera. A rua com três imóveis, as novas rotinas, o interior definitivo e o polimento da região pertencem às próximas etapas.
- **Objetivo** · Estabelecer um padrão de produção HD-2D que tenha evidência em Blender e Godot e possa ser aprovado antes de ser multiplicado.
- **Proteção** · Branch `art-rework-hd2d`, base `b597c40`, com alterações locais preexistentes preservadas. O laboratório usa `art_lab/`. A campanha, o combate e o salvamento não fazem parte deste recorte.
- **Ferramentas** · Blender portátil 4.5.0 e Godot 4.7.2. Forward+ já executou via Vulkan na GeForce RTX 5060. A máquina apresentou cerca de 15,4 GiB de RAM e 57,6 GiB livres no início da sessão. ImageGen integrado produziu os materiais pintados. Krita, GIMP, LibreSprite, Aseprite, FFmpeg e Python de sistema não foram localizados no PATH. O Blender fornece Python.
- **Recursos** · Base de Daniel Andersson e AnyRPG, mobília de System G6, plantas de Yughues, árvore de MockingLaugh e pavimento Poly Haven, todos CC0. O sprite de teste de Vircon32 está sob CC BY 4.0. Fontes baixadas em `build/art-lab/source/` e receita em `tools/prepare_art_lab.py`.
- **Implementado** · `Laboratorio HD-2D.cmd` carrega os GLBs da casa e do interior de teste. F2 alterna perspectiva e luz da tarde com ortográfica e céu mais frio. As duas versões foram fotografadas. O percurso gravado usa deslocamento e interação reais, entra no interior e retorna ao exterior.
- **Última verificação** · Godot Forward+ e Compatibility rodaram na RTX 5060. A gravação tem 224 quadros a 24 FPS e registrou `ART_ROUND_TRIP_OK`. Capturas, render do Blender e medição em [prova-arte-blender.md](docs/prova-arte-blender.md).
- **Ponto de retomada** · Abrir `build/art-lab/coastal_exterior.blend` e compor manualmente o pátio com peças licenciadas de comércio e de orla. Corrigir a escala da cantaria e o recuo das aberturas. Fotografar novamente com a câmera em perspectiva. A casa ainda não estabelece o padrão necessário para multiplicar o kit. O personagem usa sprite de avaliação e o interior de laboratório permanece fora da campanha.
