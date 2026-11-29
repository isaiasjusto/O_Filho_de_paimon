# Validação da Fase 4

## Testes executados

| Área | Caso exercitado na Unreal | Resultado |
| --- | --- | --- |
| Compilação | Editor Win64 Development, MSVC 14.52, SDK 10.0.26100 | Compilou. O UnrealBuildTool informou que o MSVC instalado é mais recente que sua versão preferencial. |
| Entrada | Eventos injetados no PlayerController, processados pelo Enhanced Input | Enter abriu um novo jogo. A velocidade medida foi 225 cm/s andando e 385 cm/s com Shift. O eixo direito injetado girou 106,4°. B abriu a pausa e A retomou. |
| Comparação | Dois processos, mesmo mapa, luz e trajetória, 374 quadros a 24 FPS | As duas variantes caminharam, correram, orbitaram e interagiram com Ivo. O 3D carregou o esqueleto, os quatro clipes e 15 materiais. |
| Narrativa | Elias antes e depois de Amaro, abertura por proximidade, escolhas, retorno a Ivo e interação na saída | As cinco cenas foram confirmadas. As respostas escolhidas abriram os registros esperados. Examinar o poste completou a sequência. |
| Persistência | Um processo gravou os dois slots alternados. Outro processo reabriu o salvamento de auditoria | A revisão mais recente recuperou a posição, o evento final, o tônico e a espada inicial. |
| Combate | Turno animado em campo 3D, casa bloqueada, desfazer, previsão, execução e turno inimigo | A posição foi preservada ao desfazer. Movimento e Estocada ocorreram no mesmo turno. O Rastejante ficou com 8 PV, Rávio com 16 PE e 37 PV após a reação. |
| Vídeos | Sequências do viewport real, renderizadas e verificadas com o Blender | Comparação de 374 quadros, narrativa de 870 quadros e combate de 232 quadros. |

O salvamento da auditoria usa um perfil separado. A versão jogável cria um checkpoint a cada evento novo e mantém a revisão anterior em outro slot. Os clipes de revisão são silenciosos. O vídeo narrativo muda a posição entre conversas para mostrar as variantes. O vídeo de comparação usa a mesma trajetória automatizada nos dois modos.

## Desempenho em 1080p

Ryzen 5 5600G, RTX 5060, 15,4 GiB de RAM, Unreal 5.8.4, DX12, Lumen e luz A. Render interno em 100%, com limite de FPS e VSync desligados. Cada modo teve cinco trechos de 20 s com a câmera orbitando, após 1,5 s de acomodação em cada ponto. Os resultados são da mesma máquina em duas sessões, uma por representação.

| Local | HD-2D FPS médio | HD-2D P95 | 3D FPS médio | 3D P95 |
| --- | ---: | ---: | ---: | ---: |
| Beco | 80,98 | 13,84 ms | 80,81 | 14,11 ms |
| Praça | 84,59 | 13,95 ms | 84,34 | 13,85 ms |
| Porto | 91,40 | 12,57 ms | 90,43 | 13,12 ms |
| Residencial | 84,99 | 14,10 ms | 85,38 | 13,72 ms |
| Capela | 84,66 | 14,37 ms | 86,31 | 13,40 ms |

O maior valor de RAM do processo entre os pontos foi 3.127 MiB no HD-2D e 3.089 MiB no 3D. A carga do mapa levou 0,88 s no HD-2D e 0,85 s no 3D com cache aquecido. As diferenças de memória e FPS dessa amostragem incluem aquecimento e cache e não isolam o custo de renderizar o personagem. A auditoria totalizou cerca de 200 s de quadros medidos. Uma sessão manual prolongada e outros perfis de hardware permanecem pendentes.

## Distribuição Win64

A geração do pacote Development Win64 terminou com sucesso em `Saved/Builds/Fase4/Windows`. O binário empacotado abriu a aldeia, carregou Rávio 3D com 15 superfícies, repetiu a auditoria de entradas e confirmou o turno tático. O trajeto automatizado entrou e saiu da taverna. A auditoria girou 418,1° em cada um de sete locais, com zero bloqueio até a cabeça de Rávio nas amostras. A Fase 3 continua no seu caminho original.

## Lacunas

A etapa inclui a aldeia e o fechamento do primeiro ato. A máquina de estados definitiva do 3D, animações de combate autoradas, novos mapas e a transição entre mapas ficam em aberto. O modelo 3D ainda tem material simples, pouca deformação entre peças e interseções pontuais da capa. A prova tática usa um Rastejante provisório e habilidades físicas. A Bola do Caos, a Convergência jogável e as cenas posteriores do prólogo ainda não estão implementadas.

A interação física com teclado, mouse e controle, assim como a operação manual dos botões da UI, segue pendente de teste. A auditoria injetou eventos de teclado, analógico e botões e verificou os efeitos no jogo. A avaliação da continuidade entre episódios e a recuperação após dano deliberado de arquivo também continuam pendentes.
