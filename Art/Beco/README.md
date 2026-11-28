# Aldeia Costeira · Beco da Cal

Abra [Beco da Cal.cmd](../../Beco%20da%20Cal.cmd). O nível principal é `/Game/BecoDaCal/Maps/L_BecoDaCal`. Use WASD ou as setas para andar, Shift esquerdo para correr e E para interagir. A taverna abre pelo batente e permite voltar pela soleira. A Casa do Sal e a Oficina de Redes têm interações externas. Ivo acompanha Rávio no exterior.

## Revisão no jogo

| Vista | Captura |
| --- | --- |
| Rua principal | [Rua principal](Evidence/Rua_principal.png) |
| Costa e desembarcadouro | [Vista costeira](Evidence/Vista_costeira.png) |
| Fachada original da taverna | [Taverna externa](Evidence/Taverna_exterior.png) |
| Salão com lareira, balcão e mesas | [Taverna interna](Evidence/Taverna_interior.png) |
| Rávio parado | [Rávio na cidade](Evidence/Ravio_parado.png) |
| Rávio andando | [Rávio em movimento](Evidence/Ravio_andando.png) |
| Beco entre a taverna e a Casa do Sal | [Beco secundário](Evidence/Beco_secundario.png) |

- [Vídeo de exploração](Evidence/Exploracao.mp4)
- [Vídeo da entrada e da saída pela taverna](Evidence/Entrada_e_saida_da_taverna.mp4)
- [Vídeo de iluminação e água](Evidence/Luz_e_atmosfera.mp4)

As seis vistas estáticas saíram da Unreal em 1440 × 960. Rávio andando é um quadro da travessia real. Os vídeos são capturas da Unreal em 1024 × 576, com 216 quadros a 24 fps. A taxa de codificação serve à revisão e não mede o desempenho da GPU.

## Produção

O FBX original da taverna aprovada é referenciado no novo nível. A revisão de cor da madeira, pedra e tecido é aplicada por instâncias de materiais exclusivas da cidade. O [Beco.blend](Beco.blend) contém os módulos novos, incluindo Casa do Sal, Oficina de Redes, beco, cais e interior. Pedras, telhas, arcos, caixilharia, móveis, redes e cordas têm volume. A prancha de materiais originais da taverna fornece as superfícies de cal, ardósia, gnaisse e carvalho para manter a unidade. O céu usa o material de nuvens fornecido pela Unreal. As referências comerciais orientaram composição e acabamento, e os elementos da cidade foram produzidos para o projeto.

A preparação de arte usa `Tools/model_beco.py` e `Tools/prepare_beco_sprites.py` no Blender. `Tools/Unreal.ps1 -Action ImportCity` reconstrói o nível no Editor. Se a importação de personagens já existir, o script reaproveita os sprites e atualiza os flipbooks e o material. O mapa anterior da taverna continua disponível para comparação.

### Folhas originais geradas com ImageGen

[Rávio](Characters/Ravio_Original.png) e [moradores](Characters/Moradores_Original.png) foram produzidos com o modo integrado de ImageGen. O processamento conserva a transparência, alinha os pés e prepara os quadros para importação no Paper 2D.

**Rávio**

> Production game sprite sheet, use case stylized original game character animation for an Unreal Engine HD-2D coastal medieval JRPG. Exactly 16 full-body small pixel art sprites in a strict equally spaced 4-column by 4-row invisible grid, each standing anchored near bottom center of its cell, boots never touch cell edge. Plain genuinely transparent RGBA background, no faked checkerboard, no grid lines, no writing, no shadows on ground, no scenery, no effects, ample transparent padding per cell. One consistent original character Rávio, an early teenage boy with tousled very dark chestnut hair, warm tan skin, dark wine short cape and scarf, simple gray-sage and flax medieval adventurer tunic, oak brown waist belt, knee-high brown boots, a little iron sword sheathed at his waist and a tiny amber oil lantern held on his right side. Appealing slightly chibi but premium pixel art, dark outline selective charcoal, tiny clear highlights, tightly controlled pixel clusters, same model and proportions all 16 frames, 48-64 pixel character silhouette faithfully enlarged. Row 1 front view facing downscreen. Row 2 back view facing upscreen. Row 3 right-facing profile. Row 4 left-facing profile. Each row uses same actual directional view in all its cells. Columns in order: neutral standing pose with both boots under body, left leg forward right leg back in a firm mid-step, passing pose one foot raised knees bent, right leg forward left leg back in a firm mid-step. Cape and lantern swing subtly matching stride. Full body visible in every cell. Square sheet. Artwork only.

**Ivo e moradores**

> Original pixel art sprite sheet for a maritime medieval JRPG, square 4 rows by 4 columns, four original non-player characters one per row, sixteen separate full-body sprites on a truly transparent RGBA background. A premium handcrafted 2D 16-bit JRPG style with sharply defined chunky outline and readable adult silhouettes. Orthographic three-quarter downscreen view. Same character in each row, matching exact proportions and colors in all four columns. In each row col 1 is standing, col 2 is left leg forward walking, col 3 is passing feet together, col 4 is right leg forward walking. Row 1: Ivo, 15-year-old apprentice fisherman, dark blond curly fringe, sea-green hooded cape, cream sleeves, brown boots, leather shoulder bag. Row 2: Lent the harbor porter, broad sun-browned man, dark knitted charcoal bonnet, gray-blue frock and rust sash. Row 3: Vanda the mature tavernkeeper, linen head scarf, long muted ochre skirt, maroon apron. Row 4: Nara the net mender and salt seller, young adult woman, brown braided hair, deep indigo blouse, natural flax apron, a small coil of hemp on the belt. Distinct faces and silhouettes. No text no grid lines no cast shadow and all figures completely separate inside cell with equal empty margins. Visible boots centered horizontally touching their own common invisible ground baseline inside each cell. No background art or extra props.

## Autoavaliação

A Casa do Sal tem leitura vertical, frontão escalonado e comércio visível. A oficina é baixa e pesada, com telhas de tom terroso, redes de cânhamo e bancada de reparo. O salão reusa a madeira, a pedra e o vidro da rua. No primeiro passe, os sprites ficaram em silhueta e o mar aparecia sob o piso. O passe seguinte resolveu as frestas e aqueceu o salão, mas exagerou o amarelo no exterior e lavou os personagens. O ajuste escolhido usa luz solar mais neutra, preenchimento do céu e um material Paper 2D com compensação de exposição, preservando a luz quente nas lanternas e na lareira.

O núcleo da rua está mais habitado, e a exploração alcança a taverna e o cais. Em comparação com o conceito, os rochedos ainda têm facetas duras, o calçamento continua regular e faltam planos urbanos distantes. O salão mantém um recorte aberto para a câmera, com mobiliário e decoração ainda pouco variados. Rávio tem uma folha própria em quatro direções. A corrida usa um ciclo mais curto com os quadros da passada existentes. Ivo e os moradores usam uma vista em três quartos e rotas locais simples. Os interiores das outras casas ficam fechados.
