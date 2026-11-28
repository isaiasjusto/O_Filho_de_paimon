# Registro de testes

## 27/11/2026 — Unificação visual da aldeia

- O teste regional verifica a sinalização das portas trancadas da forja e da igreja, a recusa de chamadas diretas para esses interiores, o tônico no exterior, a ida e volta da taverna com Rávio e Ivo em HD-2D e a saída bloqueada da demonstração. O percurso normal do prólogo segue disponível.
- O Godot gerou dois vídeos a 24 fps. A [exploração](screenshots/arquivo-godot/aldeia-unificada-exploracao.mp4) tem 478 quadros e mostra a tentativa nas duas portas fechadas. A [ida e volta da taverna](screenshots/arquivo-godot/aldeia-unificada-taverna-ida-e-volta.mp4) tem 423 quadros e percorre as duas transições. O teste local confirmou que Rávio sobe o desnível da igreja.
- [Rua](screenshots/aldeia-unificada-rua.png) e [taverna](screenshots/aldeia-unificada-taverna.png) renderizadas em Forward+ na RTX 5060. Aprovação artística pendente.

## 27/11/2026 — Reconstrução artística, branch `art-rework-hd2d`

- A exploração regional passou em Forward+ (Vulkan) e Compatibility (OpenGL) no Godot 4.7.2 com a RTX 5060. Os testes de abertura, caminhada, inicialização e conclusão do prólogo passaram.
- As gravações foram renderizadas no Godot em 1280 × 720 a 24 fps. A [exploração](screenshots/arquivo-godot/aldeia-rework-exploracao.mp4) tem 931 quadros (38,8 s), a [caminhada e corrida](screenshots/arquivo-godot/aldeia-rework-passadas.mp4) têm 298 (12,4 s) e a [rotina dos moradores](screenshots/arquivo-godot/aldeia-rework-moradores.mp4) tem 650 (27,1 s). No teste de rotinas, os cinco moradores percorreram seus trajetos, houve conversa na banca e entrada por uma porta enquanto Rávio permaneceu parado.
- [Rua](screenshots/aldeia-rework-rua.png), [taverna](screenshots/aldeia-rework-taverna.png) e [cais](screenshots/aldeia-rework-cais.png). A captação foi feita com percursos automatizados dentro do jogo. A avaliação artística continua pendente.

## 27/11/2026 — Aldeia HD-2D

- Godot 4.7.2 no Windows, GeForce RTX 5060. Exploração e transições regionais passaram em Forward+ (Vulkan) e Compatibility (OpenGL), ambas com `REGION_OK`.
- Abertura e caminhada, inicialização e percurso do prólogo passaram com `OPENING_AND_WALK_OK`, `SMOKE_OK` e `PROLOGUE_OK`.
- A [gravação](screenshots/aldeia-hd2d-exploracao.avi) registra 437 quadros em 1280 × 720 a 24 fps. Mostra o recrutamento de Ivo, o desnível do cais e a entrada na taverna. [Praça](screenshots/aldeia-hd2d-rua.png), [cais](screenshots/aldeia-hd2d-cais.png) e [taverna](screenshots/aldeia-hd2d-taverna.png).
- A aprovação artística segue pendente. A avaliação gráfica ocorreu em uma GPU. A versão de compatibilidade conserva o percurso e a geometria e simplifica o pós-processamento.

## 27/11/2026
- Inicialização headless da cena principal: aprovado.
- Script de smoke test: aprovado (`SMOKE_OK`).
- Verificação de registro de classes e scripts no editor: aprovada, sem erros de análise.
- Renderização visual interativa: passível de validação manual pelo executável Godot; visual vetorial ampliado nesta versão.

## 27/11/2026 — Etapa 02

Godot 4.7.2 no Windows. Inicialização com `SMOKE_OK` e teste completo com `PROLOGUE_OK`, também executado com renderização OpenGL.

- Foco de menu, configurações persistidas, Novo Jogo e retomada pelo checkpoint.
- Introdução, movimento e desvio de obstáculos, fala de morador, baú e transições entre ambientes.
- Prévia de caminho e cancelamento, ordem de movimento seguida de ataque, fila de dois aliados, alcance, afinidades, aviso do Eco e turnos inimigos.
- As cinco batalhas foram vencidas com ordens e IA reais. A derrota foi provocada no teste para verificar a opção de repetir e o reinício dos PV.
- Diálogo, histórico, reprodução automática, libertação, Convergência e encerramento do prólogo.

Para repetir com o Godot 4 no PATH:

```powershell
godot --headless --path . --script tests/smoke_test.gd
godot --headless --path . --script tests/prologue_test.gd -- --test-profile
godot --path . --script tests/prologue_test.gd -- --test-profile --capture
```

O teste usa perfis separados para preservar o salvamento do jogador. As dez capturas de `docs/screenshots/` foram extraídas da janela do jogo. Os testes automatizados não substituem sessões de balanceamento com jogadores ou uma verificação com controle físico.

## 27/11/2026 — Abertura e animação de exploração

- `OPENING_AND_WALK_OK` em modo headless e na janela do Godot para Windows. Na execução completa, a abertura atravessou os oito planos em 80 segundos, com a trilha no canal Música, e voltou ao menu.
- O teste verificou pular durante a transição de entrada, repetir a abertura, sair com Esc e preservar o checkpoint. Também verificou as poses de caminhada e corrida, a orientação em profundidade, o repouso após desacelerar e a reação de interação.
- `PROLOGUE_OK` na regressão do jogo, incluindo as transições e as cinco batalhas.
- Capturas da janela do jogo em `docs/screenshots/abertura-*.png` e `docs/screenshots/movimento-corrida.png`.

```powershell
godot --headless --path . --script tests/opening_test.gd -- --test-profile
godot --path . --script tests/opening_test.gd -- --test-profile --capture --full
```

## 27/11/2026 — Aldeia e percurso regional

- `REGION_OK` na janela do Godot com OpenGL. O teste verificou caminhada e passos por distância, desvio e bloqueio do poço, variação de luz em repouso, rotina do pescador, recrutamento e acompanhamento de Ivo, mapa, item na forja, retorno pelas três portas e entrada no encontro do bosque.
- `PROLOGUE_OK` atravessou a nova rota, venceu a emboscada e percorreu a descida até o encerramento. `OPENING_AND_WALK_OK` verificou novamente a abertura e as poses de exploração.
- As capturas `regiao-*.png` e o vídeo `regiao-movimento.avi` mostram a renderização do jogo, com percurso por pontos na rua e entrada na taverna. O teste usa perfil separado.

```powershell
godot --path . --script tests/region_test.gd -- --test-profile --capture
godot --path . --write-movie res://docs/screenshots/regiao-movimento.avi --fixed-fps 24 --script tests/region_test.gd -- --test-profile --capture --video
```
