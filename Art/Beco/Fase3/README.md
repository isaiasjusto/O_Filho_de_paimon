# Aldeia Costeira · Fase 3

A aldeia reutiliza a taverna, a Casa do Sal, a Oficina de Redes e os sprites aprovados. A expansão liga sete regiões e acrescenta 23 construções principais, incluindo a capela. O caminho da saída oferece o primeiro vislumbre do exterior da aldeia.

## Jogar

Abra [Beco da Cal.cmd](../../../Beco%20da%20Cal.cmd) para jogar com a Unreal instalada. Para gerar a distribuição Win64 local, execute `Tools/Unreal.ps1 -Action PackageCity`. O executável e os arquivos que o acompanham ficam em `Saved/Builds/Fase3/Windows`. Para experimentar o modo de desempenho pela Unreal, abra `Beco da Cal.cmd -Performance`. Esse modo usa TSR com escala interna de 88%.

| Ação | Teclado e mouse | Controle |
| --- | --- | --- |
| Caminhar | WASD ou setas | Analógico esquerdo |
| Correr | Shift esquerdo | Segurar o clique do analógico esquerdo |
| Girar a câmera | Segurar o botão direito e mover o mouse | Analógico direito |
| Aproximar e afastar | Roda do mouse |  |
| Recentrar | Home ou botão do meio | Clique do analógico direito |
| Sensibilidade | `-` e `=` | Direcional esquerdo e direito |
| Interagir ou avançar a conversa | E | A |
| Fechar conversa | Esc | B |
| Alternar iluminação A, B e C | F6 |  |

A sensibilidade fica nas configurações locais do jogador. A câmera recolhe ao detectar uma superfície entre Rávio e a lente e retorna suavemente. Telhas e paredes internas que aceitam recorte perdem opacidade localmente quando encobrem o personagem e recuperam a opacidade após a passagem. O diálogo bloqueia o deslocamento até fechar.

## Capturas da Unreal

| Vista | Imagem |
| --- | --- |
| Aldeia | [Panorama](Panorama.png) |
| Caminho de entrada | [Entrada](Entrada.png) |
| Rua da taverna | [Beco](Beco.png) |
| Mercado e poço | [Praça](Praca.png) |
| Cais | [Porto](Porto.png) |
| Quintais | [Residencial](Residencial.png) |
| Capela dos Sete | [Capela](Capela.png) |
| Caminho de saída | [Saída](Saida.png) |
| Salão | [Taverna](Taverna.png) |
| Conversa | [Diálogo](Dialogo.png) |
| Iluminação no mesmo ponto | [A · Tarde costeira](Luz_A.png) · [B · Dia melancólico](Luz_B.png) · [C · Entardecer sombrio](Luz_C.png) |

- [Percurso contínuo pela aldeia](Percurso_da_aldeia.mp4)
- [Órbita da câmera no Beco da Cal](Camera_360.mp4)
- [Conversas com três moradores](Conversas.mp4)
- [Entrada e saída da taverna](Entrada_e_saida_da_taverna.mp4)
- [Desempenho e cobertura dos testes](VALIDACAO.md)

## Arte, narrativa e fontes

As casas novas usam cinco famílias com escala, altura, telhados, acabamentos e props próprios. A praça tem poço e comércio. O porto tem embarcações, redes, gaivotas e embarcadouros. A capela usa um emblema original dos sete arcanjos, com devoção e dúvidas apresentadas nos diálogos dos moradores.

O texto dos 21 moradores está em [Moradores.csv](../Dialogue/Moradores.csv), importado para uma Data Table. O elenco reutiliza quatro bases de sprite com variações de cor, altura e disposição. As rotas curtas usam NavMesh quando há caminho completo e checam o piso local. Ivo segue Rávio na rua. Os oito sons ambientais e de passos são recursos originais sintetizados para o projeto.

As fontes editáveis estão em `Art/Beco`, `Art/Tavern` e `Tools`. `model_beco.py -- --phase3` reconstrói os FBX. `prepare_cal_street.py` separa a orla expandida. `model_cal_audio.py` reproduz as oito fontes WAV. `Tools/Unreal.ps1 -Action ImportPhase3` atualiza a composição. A variável `CAL_REBUILD_DISTRICTS=1` força a reimportação das malhas editadas mesmo com `CAL_REUSE_ASSETS=1`. O modelo original da taverna ficou preservado no checkpoint `4cb5706`.

A etapa cobre a aldeia. A taverna é o interior visitável. Algumas fachadas se repetem no panorama e o acabamento das transições entre o calçamento e as margens ainda varia entre os bairros. A aprovação artística desta expansão está em aberto. A saída, a capela e os rumores permanecem como ambientação, sem introduzir os acontecimentos do prólogo.
