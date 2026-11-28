# O Filho de Paimon

Prólogo jogável de um RPG tático isométrico em português brasileiro, desenvolvido no Godot 4.

## Executar

No Windows, abra `Jogar no Windows.cmd`. O atalho usa o Godot instalado via WinGet ou disponível no PATH. Também é possível abrir `project.godot` no Godot 4.7 e pressionar F6 na cena principal ou F5 no projeto.

Para avaliar a rua, o cais e a Taverna da Maré, abra **Aldeia HD-2D.cmd**. A demonstração começa na praça com Forward+, mantém o progresso apenas durante a sessão e termina nos limites da aldeia. A taverna é o interior disponível. A forja, a igreja e a estrada estão fechadas nesse modo. Em hardware sem Vulkan, execute `godot --path . --rendering-method gl_compatibility -- --aldeia-demo` na pasta do projeto com o Godot disponível no PATH.

O jogo salva as configurações e o início do último ambiente ou batalha alcançado. **Continuar** retoma esse ponto. **Novo Jogo** começa pela introdução.

**Assistir abertura** reproduz a montagem de 80 segundos. Use **Pular** ou Esc para voltar ao menu.

O prólogo começa na aldeia costeira. Procure Ivo junto ao poço, visite a taverna e encontre o estojo do ferreiro no exterior da forja antes de seguir à Estrada dos Peregrinos. As portas da forja e da igreja ficarão fechadas até a revisão de seus interiores. Use **E** no teclado ou **A** no controle para falar, examinar objetos e atravessar portas. **M** ou **Back** abre o mapa regional. O mapa marca os lugares descobertos conforme você chega a eles.

## Controles

- Menu e diálogo: setas, Enter, Espaço ou mouse.
- Exploração: WASD, setas, analógico esquerdo ou clique. Shift ou LB para correr, E ou A do controle para interagir.
- Combate: clique em um aliado ou use Tab. M abre movimento, A prepara o corte, D enfileira Guarda. Clique no destino e, depois, em um inimigo ao alcance. X executa a fila, Z desfaz a última ordem e F encerra o turno.
- C enfileira Convergência quando o Filho de Paimon está disponível. Q/E giram a perspectiva e +/− ajustam o zoom no mapa.

## Estrutura

- `scenes/` e `src/`: cenas, transições, narrativa e exploração.
- `src/tactical/`: planejamento, terreno, IA e apresentação do combate.
- `assets/art/`: ilustrações e atlas originais. [Origens dos recursos](docs/art_sources.md).
- `docs/screenshots/`: capturas do Godot em execução.
- `tests/`: inicialização e percurso completo do prólogo.
