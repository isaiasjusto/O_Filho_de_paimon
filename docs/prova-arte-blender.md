# Prova de conceito de produção artística

A cena isolada `art_lab/preview.tscn` testa uma construção importada, o térreo da taverna, um pequeno pátio, vegetação pintada e um personagem. No Windows, abra `Amostra de Arte.cmd`. Ande com WASD ou as setas. Pressione E junto à porta e Esc para sair. A cena é independente do prólogo e não grava o progresso.

## Arquivos e origem

- A casa deriva de [Medieval Tavern, Daniel Andersson](https://opengameart.org/content/medieval-tavern) e o térreo deriva de [Medieval Tavern Interior, AnyRPG](https://opengameart.org/content/medieval-tavern-interior), ambos CC0. Os arquivos Blender foram adaptados com corte das paredes próximas da câmera, ajuste da paleta, conversão dos materiais legados para materiais Principled e composição do mobiliário.
- A mobília e os utensílios vêm de [Medieval Tavern Props Pack, System G6/Qoma](https://opengameart.org/content/medieval-tavern-props-pack), CC0.
- As plantas vêm de [Free Handpainted Plants, Yughues](https://opengameart.org/content/free-handpainted-plants), CC0. O material de piso é [Cobblestone Floor 001, Rob Tuytel / Poly Haven](https://polyhaven.com/a/cobblestone_floor_001), CC0.
- O personagem de avaliação usa um recorte sem retratos do arquivo [RPG character sprites, Vircon32 (Carra)](https://opengameart.org/content/rpg-character-sprites-0), arte inicial encomendada a Ley (@yankonnin), sob [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). O recorte conserva os quadros originais. A vista lateral é espelhada em jogo e a fase da animação acompanha o deslocamento.
- Os GLBs estão em `art_lab/assets/`. Os arquivos editáveis gerados no Blender e as gravações ficam localmente em `build/art-lab/`. A receita de montagem é `tools/prepare_art_lab.py`. Os originais são preservados em `build/art-lab/source/`.

## Curadoria

A [galeria oficial de Final Fantasy Resonance](https://press.it.square-enix.com/FINAL-FANTASY-RESONANCE) orienta a comparação de escala, separação dos planos e contraste entre luz ambiente e iluminação localizada. As imagens de referência permaneceram fora dos recursos do jogo.

O modelo CC0 oferece uma base para testar a produção com Blender. A captura confirma que as proporções, os materiais importados e o sprite podem ser avaliados juntos dentro do Godot. O pátio ainda parece vazio, as superfícies fototexturizadas legadas destoam do acabamento pintado e o sprite tem um ciclo curto. Para definir o padrão do jogo, o recorte precisaria de uma casa e um interior no mesmo kit com atlas pintado de pedra, madeira e telhas, vegetação coerente com a mesma paleta, além de um sprite original de Rávio com quadro de contato, passagem e apoio bem definidos.

Como opção comercial para o interior, [Stylized Medieval Tavern – Interior Pack](https://www.fab.com/listings/6bbe966f-f3cb-4314-81da-a809d80f3125) inclui arquivos Blender e FBX e uma cena montada. O [Stylized Tavern Kit](https://www.fab.com/listings/017bcc52-dc4c-4875-833b-ada5f8b9bd2c) cobre exterior e interior e declara modelagem procedural com acabamento de um artista. Ele só faz sentido se as peças individuais tiverem o acabamento desejado e forem compostas manualmente na prova de conceito. A [licença padrão da Fab](https://www.fab.com/eula?lang=pt-br) admite ferramentas compatíveis e restringe a redistribuição dos arquivos como recursos independentes. Nenhum pacote pago foi adquirido.

## Motor gráfico

- **Godot.** A importação nativa de GLB e a iluminação Forward+ são suficientes para avaliar um recorte desta escala. O motor atual conserva o código e os sistemas já implementados. [Importação de cenas 3D](https://docs.godotengine.org/en/latest/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html)
- **Unity.** URP, Cinemachine e Pixel Perfect Camera favorecem o controle de câmera e sprites quando a equipe já produz nesse fluxo. A composição 2D/3D e a integração das luzes ainda precisariam de testes específicos. [Unity Learn](https://learn.unity.com/article/2d-in-unity-tech-art-essentials)
- **Unreal.** Lumen favorece a iluminação indireta dinâmica. Paper 2D oferece sprites e flipbooks para integração em 3D. O ganho justificaria uma comparação com o mesmo GLB e o mesmo sprite antes de considerar o custo de portar combate, salvamento e narrativa. [Lumen](https://dev.epicgames.com/documentation/en-us/unreal-engine/lumen-global-illumination-and-reflections-in-unreal-engine) · [Paper 2D](https://dev.epicgames.com/documentation/unreal-engine/paper-2d-overview-in-unreal-engine)

A avaliação acima é documental. Somente o Godot foi executado. O projeto continua no motor atual.

## Laboratório costeiro

`Laboratorio HD-2D.cmd` abre a variante costeira da cena isolada. O script Blender exporta `coastal_exterior.glb` e `coastal_interior.glb`, com uma malha contínua para o terreno e materiais aplicados às malhas e UVs. Os editáveis ficam em `build/art-lab/`. A árvore usa o [Stylized Tree de MockingLaugh](https://opengameart.org/content/stylized-tree-0), CC0, com a máscara foliar preservada e adaptada para verde costeiro. A prancha original `art_lab/source/material_atlas.png` foi criada com ImageGen e recortada no Blender. A direção dos materiais usa quatro áreas planas e repetíveis, com telha curva em terracota vinho, cantaria cinza com líquen, madeira de carvalho envelhecida e reboco de cal. A prancha serve como albedo.

| Evidência | Resultado observado |
| --- | --- |
| [Perspectiva](screenshots/costa-a-perspectiva.png) · Godot | A distância focal conserva o desenho dos frontões e deixa a orla visível. O pátio aberto e as bordas do terreno ainda deixam o conjunto isolado. |
| [Ortográfica](screenshots/costa-b-ortografica.png) · Godot | As telhas e a varanda ganham destaque. O recorte do telhado e a vista superior acentuam a sensação de maquete. |
| [Interior](screenshots/costa-interior.png) · Godot | A lareira cria um foco quente. A parede junto à escada compete com o balcão, e o corte ainda revela aberturas e bordas sem acabamento. |
| [Render do Blender](screenshots/costa-blender.png) · Eevee | Confirma a presença e a leitura do relevo, da malha e dos materiais antes da importação. O mar do Blender é uma superfície com cor de referência. |
| [Vídeo](screenshots/costa-laboratorio.avi) · Godot | 9,33 s a 24 FPS, com caminhada, troca de perfil, entrada e saída. O registro terminou em `ART_ROUND_TRIP_OK`. |

A perspectiva do perfil A é a candidata para o próximo passe. Forward+ rodou em Vulkan e Compatibility em OpenGL na RTX 5060, em 1280 × 720, com limite de FPS e VSync desligados. Em aproximadamente quatro segundos por perfil, o p95 foi de 1,12 ms em Forward+ e 1,67 ms em Compatibility, com médias de 992 e 910 FPS. A medição cobre uma cena pequena e não prevê o desempenho com a rua e os NPCs. SSAO e a gradação do Forward+ são parte da avaliação visual de desktop.

### Avaliação interna do recorte

| Categoria | /10 | Defeito observado e próximo ajuste |
| --- | ---: | --- |
| Modelagem | 5 | Varanda, chaminés e frontões têm volume. Recuar as janelas e detalhar os encontros entre vigas e alvenaria. |
| Texturas | 5 | O desenho das telhas é legível. Reduzir a repetição e ajustar as UVs da pedra. |
| Materiais | 5 | Madeira e reboco já se distinguem. Diminuir a saturação do vidro e calibrar a pedra entre exterior e interior. |
| Iluminação | 5 | O sol separa a fachada da varanda. Introduzir preenchimento suave e rever a luz junto à lareira. |
| Composição | 4 | O pátio vazio ocupa muito do quadro. Agrupar comércio junto ao acesso e enquadrar pelas bordas da orla. |
| Profundidade | 5 | A casa projeta sombra e o terreno tem um desnível real. Criar planos intermediários e ocultar a borda distante do terreno. |
| Personagens | 3 | O sprite de avaliação permite conferir escala. Desenhar Rávio com a silhueta e os acessórios da bíblia visual. |
| Animações | 4 | A passada acompanha o deslocamento. Corrida, transições e vistas desenhadas separadamente ainda estão pendentes. |
| Vegetação | 4 | A árvore tem ramificação e folhagem recortada. Acrescentar massas baixas agrupadas e variar alturas. |
| Interiores | 4 | O trajeto e o foco na lareira funcionam. Recompor parede, balcão e mesas como um salão com circulação. |
| Consistência artística | 4 | A paleta de pedra e madeira aproxima as cenas. A escala dos materiais e o desenho das aberturas ainda divergem. |
| Integração 2D/3D | 5 | A sombra de contato e a oclusão situam o sprite. Calibrar o tamanho aparente e a resposta cromática ao fogo e à sombra. |
| Atmosfera | 4 | Sol e sombra deixam a casa legível. O mar tem ondulação repetitiva e o horizonte pede um enquadramento melhor. |
| Naturalidade da exploração | 4 | O percurso é contínuo e o jogador controla o personagem. Faltam motivos para circular pelo pátio e sinais de uso do espaço. |
| Desempenho | 8 | Os dois renderizadores executaram com folga nesta cena e neste desktop. Medir em hardware mais modesto com a densidade final. |

As notas se referem ao laboratório. A rua com três casas, as rotinas de NPCs e os vídeos da região demonstrativa pertencem às etapas que dependem da casa modelo.
