# Arquitetura técnica

A demonstração da aldeia monta arquitetura, vegetação e mobiliário em `src/region/diorama/workshop.gd` com MultiMeshes agrupadas por geometria e material. O cenário calcula a altura da calçada, dos degraus e do tablado sobre o grafo de navegação 2D existente. Forward+ combina luz direcional, luminárias locais, sombras dinâmicas, oclusão ambiente, bloom e profundidade de campo. O modo de compatibilidade conserva luz direta, sombras e animações. Iluminação global dinâmica e importação de GLTF ficaram fora deste recorte.

Godot 4 e GDScript. A cena `main.tscn` é o ponto de entrada. `src/main.gd` troca as cenas e coordena o escurecimento. `src/descent.gd` descreve as conexões, textos locais e formações. `GameState` valida e persiste checkpoints e configurações, registra os comandos de exploração e delega áudio a `soundscape.gd`.

- `src/exploration.gd` movimenta o personagem no plano ilustrado. A câmera desloca o cenário e atores sob a interface. O limite poligonal, os obstáculos e os pontos de interação são definidos nas coordenadas da pintura.
- `src/narrative.gd` controla apresentação, velocidade e histórico. `src/prologue_text.gd` contém as falas.
- `src/exploration_actor.gd` usa `AnimatedSprite2D` e atlas de poses para acompanhar a velocidade e a direção reais de Rávio. A exploração continua usando navegação e colisão próprias. A troca de orientação preserva a fase da passada quando o personagem já está em movimento.
- A cena `scenes/opening.tscn` reproduz os oito planos definidos em `src/opening/cut_list.gd`. A montagem anima enquadramento, sprites, luz e partículas. O áudio usa o canal Música e reduz temporariamente o ambiente do menu.

## Região demonstrativa

`scenes/region.tscn` combina câmera ortográfica, terreno modular 3D, paredes/portas e mobiliário independentes com personagens `AnimatedSprite3D`. A geometria e a transparência recortada dos sprites permitem que construções e árvores cubram quem passa atrás. A aldeia, os interiores e os trechos da rota são definidos em `src/region/layout.gd`. O módulo `scenery.gd` cria e anima chão, fachadas, telhados, água, brilhos, fumaça e vegetação.

Os personagens se movem com `CharacterBody3D` e volumes estáticos. A grade A* usa as mesmas caixas de bloqueio, com margem para o raio dos atores. `walker.gd` alterna caminhada e pausas para moradores. Ivo recalcula rotas ao redor de obstáculos para alcançar uma posição próxima de Rávio. A passada usa a distância realmente percorrida após a resolução de colisão, com cadências diferentes para caminhada e corrida. Os vazios da aldeia são planos navegáveis, e os interiores são apresentados em corte para manter a leitura dos móveis.

A navegação regional tem seis destinos, sem viagem rápida. O salvamento registra a região mais distante, a chegada de Ivo, o tônico coletado e a vitória no bosque. As chaves internas da descida (por exemplo `lighthouse`) foram mantidas para que saves anteriores possam ser carregados. Os andares subterrâneos continuam usando os cenários ilustrados do protótipo.
- `src/tactical/rules.gd` concentra atributos, habilidades, ocupação, busca em largura e validação de ordens. `enemy_brain.gd` decide movimentos, ataques, preparações e rupturas.
- `src/tactical/field.gd` projeta altura, ordena sprites e anima deslocamento e impacto. `src/combat.gd` controla a interface e a execução das ordens.

## Limites desta implementação

Os andares subterrâneos ainda usam pinturas isométricas fixas com colisão 2D, navegação por AStarGrid2D e deslocamento de câmera. O terreno tático usa projeção 2D rotacionável com cenário fixo ao fundo. Os golpes usam interpolação de sprites com efeitos procedurais. A Convergência usa um sprite próprio com efeitos do Abismo. Vozes usam acentos sonoros sintetizados. O checkpoint recupera a fase e reinicia a posição ou o encontro. A configuração de resolução se aplica ao modo janela, e tela cheia usa a resolução da área de trabalho.
