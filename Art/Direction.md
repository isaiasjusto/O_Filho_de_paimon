# Beco da Cal

[Conceito original de exterior](Beco_da_Cal_conceito.png) gerado com ImageGen integrado e preservado como referência de modelagem. A rua desce pela sombra para o oceano. A taverna tem ardósia azul, galeria curva de carvalho e vidro âmbar. A casa do sal usa cal clara e frontão escalonado. A oficina de redes tem granito, águas de cobertura assimétricas e uma varanda de trabalho voltada para o mar. Essa direção exige três silhuetas próprias.

Trabalhar em centímetros no Unreal e metros no Blender. Fixar a altura da porta, os degraus e o ponto de contato dos pés antes dos detalhes. Construir as fachadas, paredes visíveis e aberturas com geometria. Modelar o rochedo e os terraços como um conjunto na altura do percurso. Preparar albedos sem luz direcional pintada, normais e roughness distintos para ardósia, carvalho, vidro e pedra molhada.

A primeira comparação usa o mesmo trajeto ao sol com dois ajustes de lente, exposição fixa, luz de janela quente e sombra fria. Lumen e sombras virtuais serão avaliados no mesmo enquadramento da RTX 5060. Habilitar Nanite apenas em malhas opacas que se beneficiem. Paper 2D usa flipbooks distintos para caminhada e corrida e filtragem nearest no sprite. Niagara serve à fumaça e às partículas visíveis. Usar Navigation Mesh para rotas e pausas simples de Ivo e moradores. Avaliar Behavior Trees só quando os estados de rotina justificarem. Sequencer servirá às capturas repetíveis e UMG às interações da taverna.

A Fab trouxe uma opção gratuita de mobília de taverna com Lumen cuja página sinaliza restrição de uso com IA. A listagem de cidade cartoon gratuita permite IA, mas seu acabamento e proporções destoam do recorte. Ambas servem à curadoria. Nenhum pacote foi adquirido ou importado. [Taverna de Baturinets](https://www.fab.com/listings/31a8cf60-40e2-4df1-894c-75ce9feb2ddb) · [Pacote Medieval Town](https://www.fab.com/listings/0f139cf2-e059-46f8-b5c1-620fb7c5dca2)

## Continuidade narrativa

Sete arcanjos dominam a humanidade. Rávio encontra Ivo. A Bola do Caos, a prisão ritual sob a torre, o sofrimento que alimenta as criaturas, os mil anos de cativeiro, a libertação, a destruição, a fuga e a Convergência fazem parte da mesma história. A demonstração artística acontece na aldeia. A reconstrução futura do combate mantém sua orientação tática.

## Prompt da prancha

Create a bespoke visual development sheet for the original game O Filho de Paimon, a medieval North Atlantic coastal lane called Beco da Cal, with no text. Wide 3:2 image. Upper 75 percent: cinematic 3/4 eye level view down a crooked narrow road toward ocean light, three distinct authored buildings: left foreground an irregular two-storey maritime inn with tall blue slate hipped roof, bowed oak gallery enclosed with bottle glass, large warm half-moon entry, striped indigo canopy; middle distance a thin salt merchant house of faded limewash with a stepped gable and a dark burgundy painted shutter; right foreground a low granite netmaker workshop with asymmetrical dormer and hanging nets along a terraced seawall. Warm sunlight across worn damp cobbles, natural greens at the masonry, cool in shadows. Stylized believable proportions and large color shapes appropriate for game mesh production, charming and gothy. Bottom strip: isolated small profile elevations of each of these exact three structures, on warm off-white background, no labels. Original architecture and original hand-painted materials, no imported franchise assets, no copies of screenshots.


## Galeria da taverna

O arquivo editável, o FBX e o render ficam em [Art/Gallery](Gallery). A faixa curva usa seis tramos envidraçados com caixilhos, perfis empilhados de carvalho, corbéis e incrustações de vidro prensado. O teste de material usa opacidade e emissão no Blender. O FBX carrega a geometria e os materiais básicos. O veio procedural da madeira ainda precisa de mapas assados ou de reconstrução no Unreal.
