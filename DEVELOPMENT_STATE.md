# O Filho de Paimon · Unreal Engine

## 28/11/2026

- **Etapa** · Preparação do ambiente e primeira direção visual de uma demonstração independente. O Godot permanece na pasta irmã.
- **Base local** · Projeto C++ Win64 voltado ao Unreal Engine 5.8, com configuração inicial de DX12, Lumen e Virtual Shadow Maps. Paper 2D, Enhanced Input e automação Python estão habilitados no descritor. Há código fonte para caminhada, corrida e seleção de flipbooks direcionais pela distância percorrida. Os flipbooks e a cena artística ainda precisam ser criados e associados no Editor.
- **Ambiente** · Blender portátil 4.5 e Git disponíveis. Auditoria local não encontrou Unreal Editor, MSVC, Windows SDK ou instalação de Paper 2D. A RTX 5060 é a referência inicial. A única unidade listada tinha cerca de 57 GiB livres. A máquina tem cerca de 15,4 GiB de RAM, abaixo da recomendação de 32 GB da Epic. [Referência de hardware da Epic](https://dev.epicgames.com/documentation/en-us/unreal-engine/hardware-and-software-specifications-for-unreal-engine)
- **Validação pendente** · A primeira compilação, criação do mapa técnico, carregamento de Paper 2D, comparação Lumen, capturas e medição de desempenho dependem do ambiente. A arte conceitual é um guia de produção. A demonstração executável e a aprovação ainda estão pendentes.
- **Retomada** · Instalar e autenticar o Epic Games Launcher, confirmar espaço no resumo do instalador, instalar o editor para Windows e o compilador e SDK correspondentes, e rodar `Tools/Unreal.ps1 -Action Doctor`. Em seguida usar `Build`, `MovementCheck` e `PlayMovementCheck`. O nível técnico é isolado do futuro mapa artístico.
- **Próximo recorte** · Criar a malha e os materiais da taverna do Beco da Cal conforme o conceito. Validar sua escala com Rávio no Editor antes de repetir a linguagem na casa do sal e na oficina de redes. A demonstração inclui Ivo, NPCs, rua costeira, água, vegetação e entrada e saída da taverna. Campanha e combate ficam para depois da aprovação.


### Evidências de preparação

- O instalador do Epic Games Launcher foi baixado e sua assinatura Authenticode é válida, emitida à Epic Games Inc. A execução aguarda autorização do usuário e o acesso à Epic pode requerer login e aceitação dos termos.
- O Blender 4.5 renderizou a galeria curva e conseguiu reimportar seu FBX em uma cena limpa. O teste encontrou 239 malhas editáveis e 25.634 faces após a exportação. [Render de Blender](Art/Gallery/Galeria_render.png)
- A galeria é a primeira peça arquitetônica. O material procedural de carvalho no .blend requer um material equivalente ou mapas assados no Unreal. Na importação, avaliar combinação em uma malha ou em módulos por janela. O render serve à revisão da peça isolada.
