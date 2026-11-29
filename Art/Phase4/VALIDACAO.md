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

## Lacunas

A etapa inclui a aldeia e o fechamento do primeiro ato. A máquina de estados definitiva do 3D, animações de combate autoradas, novos mapas e a transição entre mapas ficam em aberto. O modelo 3D ainda tem material simples, pouca deformação entre peças e interseções pontuais da capa. A prova tática usa um Rastejante provisório e habilidades físicas. A Bola do Caos, a Convergência jogável e as cenas posteriores do prólogo ainda não estão implementadas.

A interação física com teclado, mouse e controle, assim como a operação manual dos botões da UI, segue pendente de teste. A auditoria injetou eventos de teclado, analógico e botões e verificou os efeitos no jogo. A avaliação da continuidade entre episódios e a recuperação após dano deliberado de arquivo também continuam pendentes.
