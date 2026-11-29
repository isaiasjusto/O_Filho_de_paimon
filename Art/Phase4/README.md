# Fase 4 · O Silêncio dos Sete

## Comparação de Rávio

O vídeo usa o mesmo trecho do Beco, luz A e percurso de câmera. Rávio HD-2D aparece à esquerda. Rávio 3D aparece à direita. A sequência mostra repouso, caminhada, corrida, órbita com deslocamento e o início de uma conversa com Ivo.

- [Vídeo lado a lado](Evidence/Comparacao.mp4)
- [Captura HD-2D](Evidence/Ravio_HD2D.png) e [captura 3D](Evidence/Ravio_3D.png)
- [Editável Blender](Ravio/Ravio.blend) e [script de produção](../../Tools/model_ravio_phase4.py)

| | HD-2D | 3D estilizado |
| --- | --- | --- |
| Representação | Flipbooks próprios em quatro direções | Malha esquelética com 9.130 vértices no Blender, 14 ossos autorados e 15 superfícies |
| Movimento | Quadro por distância percorrida e histerese na troca de direção | Quatro ciclos autorados de repouso, caminhada, corrida e gesto de conversa |
| Integração | Sombra e iluminação da figura, silhueta pixelada | Sombras volumétricas, iluminação sobre a geometria, giro interpolado |
| Custo de produção | Direções e poses adicionais exigem novas pranchas | Rig e poses reaproveitáveis, com acabamento e transições ainda em prova |

A escolha do formato está aberta. O jogo inicia em HD-2D e a opção 3D afeta apenas Rávio. A versão 3D usa a mesma cápsula, câmera e entrada. Os quatro ciclos são reproduzidos por código. Uma máquina de estados em Animation Blueprint fica para depois da escolha.

## Primeira sequência jogável

Ivo comenta a marca do remo, Amaro lembra de um rito do cais e Elias reage ao que Rávio já ouviu. Depois de falar com Ivo outra vez, o jogador pode chegar à saída e examinar o poste partido. Os 21 moradores têm falas reescritas. As variantes, escolhas e eventos vêm da [tabela de diálogos](../Beco/Dialogue/Moradores.csv). O teste abre um diálogo sem a informação prévia e mostra a variante depois de ouvir Amaro.

- [Vídeo do prólogo e das respostas condicionais](Evidence/Prologo.mp4)
- [Menu principal](Evidence/Menu.png), [escolha no diálogo](Evidence/Escolha.png) e [saída da aldeia](Evidence/Saida.png)

O vídeo de revisão reposiciona Rávio entre as conversas para apresentar as variantes. A sequência jogável usa a exploração livre da aldeia para ligar os locais.

## Prova tática

O ensaio é acessível com `-CalTactics` no executável ou com `-Tactics` no atalho do projeto. A arena tem sete por cinco casas, duas obstruções, terreno de altura variável e um Rastejante provisório. Selecione Rávio, planeje até três casas de movimento e uma ação, confira a previsão e execute a fila. É possível cancelar antes da execução. O Rastejante se aproxima e responde ao fim do turno. **B ou Esc** desfaz uma ordem pendente e retorna quando a fila está vazia.

- [Vídeo do turno tático](Evidence/Combate.mp4) e [captura da fila de ações](Evidence/Combate.png)

## Continuação do prólogo

O Ato I termina na aldeia. A passagem futura usa um checkpoint de borda antes de carregar o caminho antigo. Caminho, papel da torre ritual e entrada da prisão precisam de volumes próprios e ganchos de evento antes da produção de cenas definitivas. Torre, prisão, libertação e reação dos arcanjos seguem em revisão criativa. A narrativa recupera do Godot o prisioneiro milenar e a autoridade dos Sete, com a descoberta distribuída entre os atos.

A separação entre exploração, `FCalTacticalRules`, dados de diálogo e salvamento permite ligar encontros a chaves de evento em outra etapa. A Bola do Caos fica prevista para um encontro autorizado pela narrativa. A futura Convergência deve aplicar modificadores temporários aos atributos e habilidades, com duração e término controlados pelo turno. Aparência, áudio e câmera devem reagir à entrada e à saída desse estado por eventos, ligados a cada transformação em dados. Nenhum efeito independente da grade exige trocar a representação de Rávio.
