# Taverna do Beco da Cal

Abra `Beco da Cal.cmd` com a Unreal 5.8.4 instalada. Ande com WASD ou as setas. Segure Shift esquerdo para correr.

## Evidências

- [Conceito e jogo lado a lado](Evidence/Conceito_e_Unreal.png)
- [Captura da taverna](Evidence/Taverna_Unreal.png)
- [Captura da rua](Evidence/Rua_Unreal.png)
- [Travessia na câmera de exploração](Evidence/Travessia_Unreal.mp4)
- [Render do Blender](Taverna_Blender.png)

A comparação usa a parte superior do conceito oficial. As vistas da taverna e da rua usam câmeras de revisão. O MP4 usa a câmera de exploração. O personagem navegável é o CoastCharacter, ainda sem os flipbooks de Rávio.

## Produção

A galeria da etapa anterior da Unreal foi incorporada à taverna. Arco, dobradiças, telhas, caixilharia, toldo, bancos, barris e molduras têm geometria 3D. Cal, ardósia, gnaisse e carvalho usam a prancha original criada com ImageGen. As texturas estão embutidas no editável Blender. O mar usa material animado no Editor.

A origem editável é `Taverna.blend`. O script `Tools/model_tavern.py` reconstrói os FBX no Blender com os arquivos de `Art/Gallery` e o atlas. `Tools/Unreal.ps1 -Action ImportTavern` reconstrói o nível `/Game/BecoDaCal/Maps/L_TavernReview` na Unreal.

### Prompt da prancha

> Generate a square 2048×2048 artist-painted material atlas for a maritime medieval Unreal Engine game tavern, planar top-down orthographic UV swatches. Exactly four equal edge-to-edge quadrants. No borders, text, specular highlights cast shadows, perspective or lighting gradient. Top-left old pale warm limewashed plaster with sparsely chipped edges and subtle damp apricot and ash-green underneath, large tonal patches not busy. Top-right dark gray blue flat split Welsh slate surface, subtle blue-violet brush strokes, fine mineral veins and sparse ochre lichen, one continuous surface without drawn tiles or joints because real model geometry forms individual shingles. Bottom-left rough coastal gneiss dark cool gray and muted sandy tones, fractured irregular mottled laminae and tiny touches of green lichen, continuous rock material without drawn mortar or rectangular blocks. Bottom-right weathered deep honey oak longitudinal grain running left to right, some fine narrow grain checks and wood color change, no plank seams. Four painterly, genuinely stylized, restrained texture maps with visible brush strokes at close inspection, drawn for original coastal dark fantasy JRPG.

## Comparação artística

A galeria, o arco e o telhado recuperam a silhueta da taverna. O toldo e a placa ainda estão mais claros e uniformes que o índigo gasto do conceito. A pedra está mais fria, com juntas mais regulares e sem os reflexos das poças do beco. A árvore emoldura a casa, mas os rochedos ao longe têm silhueta rígida e a água precisa de mais variação e espuma junto à costa. A integração dos sprites com luz e sombra ainda precisa ser validada para a leitura HD-2D.

A porta permanece fechada. O interior, a casa do sal, a oficina de redes, Rávio, Ivo e os moradores continuam pendentes. A rua serve para revisar proporção, iluminação e navegação antes da expansão. A aprovação artística segue aberta.
