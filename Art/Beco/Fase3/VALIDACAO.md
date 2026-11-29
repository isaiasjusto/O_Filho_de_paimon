# Validação da Fase 3

## Desempenho em 1080p

Medição com Unreal 5.8.4, DirectX 12, Lumen, sombras virtuais e a luz A na máquina com Ryzen 5 5600G, RTX 5060 e 15,4 GiB de RAM física. Limite de FPS e VSync desativados. Cada ponto teve 1,5 s de acomodação e cerca de 4 s de amostragem dos intervalos entre quadros. GPU e VRAM são leituras do adaptador a cada 500 ms, incluindo os demais processos. Os vídeos usam passo de simulação fixo.

### Escala interna de 100%

| Região | Quadros | FPS médio | Quadro médio | P95 | RAM do jogo | GPU média | Pico de VRAM |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Beco | 322 | 80,17 | 12,47 ms | 14,86 ms | 2.980 MiB | 91,9% | 4.722 MiB |
| Praça | 346 | 86,08 | 11,62 ms | 13,11 ms | 3.026 MiB | 94,4% | 4.707 MiB |
| Porto | 365 | 90,92 | 11,00 ms | 12,32 ms | 3.028 MiB | 94,0% | 4.705 MiB |
| Residencial | 361 | 90,09 | 11,10 ms | 12,30 ms | 3.028 MiB | 94,4% | 4.703 MiB |
| Capela | 362 | 90,30 | 11,07 ms | 13,69 ms | 3.028 MiB | 90,9% | 4.703 MiB |

### Escala interna de 88% com TSR

| Região | Quadros | FPS médio | Quadro médio | P95 | RAM do jogo | GPU média | Pico de VRAM |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Beco | 371 | 92,45 | 10,82 ms | 12,17 ms | 2.974 MiB | 94,6% | 4.514 MiB |
| Praça | 386 | 96,16 | 10,40 ms | 11,85 ms | 2.990 MiB | 91,4% | 4.514 MiB |
| Porto | 377 | 94,07 | 10,63 ms | 13,01 ms | 2.991 MiB | 85,8% | 4.514 MiB |
| Residencial | 374 | 93,31 | 10,72 ms | 14,18 ms | 2.991 MiB | 89,6% | 4.517 MiB |
| Capela | 345 | 86,15 | 11,61 ms | 15,46 ms | 2.985 MiB | 77,0% | 4.516 MiB |

A carga do mapa com cache aquecido levou 0,85 s na primeira rodada e 0,64 s na segunda. O cronômetro da Unreal mede a carga do nível e termina antes da acomodação do render. As cinco amostras atingiram a meta de 60 FPS médios com as duas escalas. A escala de 88% reduziu o pico de VRAM na amostra em cerca de 205 MiB. A capela apresentou uma rodada mais lenta a 88%. As medições são curtas e fixas, específicas para esse hardware.

Foram testadas duas configurações de Nanite. A configuração generalizada reduzia o detalhe de caixilhos e ferragens. A configuração escolhida mantém geometria convencional nos edifícios e Nanite com preservação de área no terreno e na orla. Os módulos agrupam a geometria por trecho. Gaivotas e brasas usam instâncias. O panorama chegou a registrar um aviso de fila do Virtual Shadow Maps em um enquadramento aberto.

## Testes automatizados na Unreal

- **Compilação e mapa** · O alvo Editor Win64 compilou. A execução em modo jogo carregou `L_BecoDaCal`, Rávio e a iluminação de partida. O pacote Development Win64 foi gerado e executado para verificar esses mesmos pontos.
- **Percurso** · Rávio percorreu 138,05 m usando movimento e colisões do jogo. A rota de 33 pontos atravessa entrada, Beco, praça, porto, residencial, capela e saída, com subida e descida dos degraus da capela. O teste usa o NavMesh para buscar desvios. A caminhada também foi exercitada no percurso da taverna.
- **Câmera** · O teste completou 480,9° por ponto em sete locais, entre eles alameda estreita, cais, degraus e taverna. As amostras tiveram zero bloqueios na linha até o rosto de Rávio. O recorte localizado dos materiais foi acionado perto das construções.
- **Diálogos** · A gravação acionou conversas com três moradores e mostrou a revelação do texto, o avanço de página e o fechamento. A tabela contém 21 entradas em português brasileiro.
- **Taverna** · O teste entrou pela porta, caminhou pelo salão, saiu pela soleira e confirmou o retorno ao Beco.
- **Áudio e luz** · O dispositivo e o mixer de áudio do Windows inicializaram. As capturas A, B e C usam a mesma câmera. Os vídeos de revisão são silenciosos e o balanço sonoro ainda depende de escuta manual.

## Cobertura manual e revisão artística

A inspeção com teclado e mouse ficou pendente porque o canal nativo do Windows retornou erro 2 ao listar janelas. Nenhum joystick físico apareceu entre os dispositivos consultados. Os vídeos e testes executaram a lógica de movimento, câmera e diálogo. A verificação física das entradas e uma sessão longa de desempenho permanecem em aberto.

A taverna é o interior visitável desta etapa. O panorama ainda evidencia repetições em algumas fachadas, sombras fortes sobre a encosta e padrões de onda no mar aberto. A expansão aguarda revisão artística antes do prólogo.
