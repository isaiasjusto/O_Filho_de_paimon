# O Filho de Paimon

RPG de fantasia medieval em desenvolvimento na Unreal Engine 5.8. A versão atual abre o Ato I de **O Silêncio dos Sete**. Rávio e Ivo começam na Aldeia Costeira e procuram a origem de uma marca encoberta na estrada.

## Jogar no Windows

- Abra `Saved/Builds/Fase4/Windows/OFilhoDePaimon.exe` no pacote local preparado. Mantenha o restante da pasta ao lado do executável.
- Com a Unreal instalada, abra [Beco da Cal.cmd](Beco%20da%20Cal.cmd). Use `-Ravio3D` para experimentar o modelo comparativo ou `-Tactics` para abrir a arena técnica.
- Para gerar o pacote, execute `Tools/Unreal.ps1 -Action PackagePhase4`. O executável da Fase 3 fica em `Saved/Builds/Fase3/Windows` e a referência no Git é `fase3-win64`.

| Ação | Teclado e mouse | Controle |
| --- | --- | --- |
| Caminhar | WASD ou setas | Analógico esquerdo |
| Correr | Shift | LB por padrão. F7 ou Configurações alterna entre LB, L3 e X |
| Orbitar | Botão direito e movimento do mouse | Analógico direito |
| Zoom e recentragem | Roda e Home ou botão do meio | R3 para recentrar |
| Interagir e confirmar | E ou Enter | A |
| Escolher respostas ou opções | Setas ou clique | Direcional |
| Pausa, voltar e cancelar | Esc | Menu ou B |
| Salvar e carregar | F5 e F9 ou menu de pausa | Menu de pausa |
| Iluminação | F6 | Configurações |

O primeiro objetivo fica no canto superior esquerdo. Os eventos da história criam checkpoints. **Continuar** abre o salvamento mais recente que passa pela validação. O diário no menu de pausa também mostra os atributos e o inventário inicial.

- [Comparação, prólogo e prova tática](Art/Phase4/README.md)
- [Validação da Fase 4](Art/Phase4/VALIDACAO.md)
- [Estado do desenvolvimento](DEVELOPMENT_STATE.md)
- [Arquivo da Fase 3](Art/Beco/Fase3/README.md)
