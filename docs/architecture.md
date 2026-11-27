# Arquitetura técnica

Godot 4 e GDScript. A cena `main.tscn` é o ponto de entrada. `src/main.gd` troca as cenas e coordena o escurecimento. `src/descent.gd` descreve as conexões, textos locais e formações. `GameState` valida e persiste checkpoints e configurações, registra os comandos de exploração e delega áudio a `soundscape.gd`.

- `src/exploration.gd` movimenta o personagem no plano ilustrado. A câmera desloca o cenário e atores sob a interface. O limite poligonal, os obstáculos e os pontos de interação são definidos nas coordenadas da pintura.
- `src/narrative.gd` controla apresentação, velocidade e histórico. `src/prologue_text.gd` contém as falas.
- `src/exploration_actor.gd` usa `AnimatedSprite2D` e atlas de poses para acompanhar a velocidade e a direção reais de Rávio. A exploração continua usando navegação e colisão próprias. A troca de orientação preserva a fase da passada quando o personagem já está em movimento.
- A cena `scenes/opening.tscn` reproduz os oito planos definidos em `src/opening/cut_list.gd`. A montagem anima enquadramento, sprites, luz e partículas. O áudio usa o canal Música e reduz temporariamente o ambiente do menu.
- `src/tactical/rules.gd` concentra atributos, habilidades, ocupação, busca em largura e validação de ordens. `enemy_brain.gd` decide movimentos, ataques, preparações e rupturas.
- `src/tactical/field.gd` projeta altura, ordena sprites e anima deslocamento e impacto. `src/combat.gd` controla a interface e a execução das ordens.

## Limites desta implementação

A exploração usa pinturas isométricas fixas com colisão 2D, navegação por AStarGrid2D e deslocamento de câmera. O terreno tático usa projeção 2D rotacionável com cenário fixo ao fundo. A movimentação e os golpes usam interpolação de sprites com efeitos procedurais. A Convergência usa um sprite próprio com efeitos do Abismo. Vozes usam acentos sonoros sintetizados. O checkpoint recupera a fase e reinicia a posição ou o encontro. A configuração de resolução se aplica ao modo janela, e tela cheia usa a resolução da área de trabalho.
