# Registro de testes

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
