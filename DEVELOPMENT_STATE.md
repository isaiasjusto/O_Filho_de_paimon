# O Filho de Paimon · Unreal Engine

## 29/11/2026 — Fase 4 · O Silêncio dos Sete

- **Base preservada** · Tag `fase3-win64` no commit `21b4182`. O pacote Win64 da Fase 3 continua em `Saved/Builds/Fase3/Windows`. O mapa, a entrada da taverna, os sprites, a navegação, o áudio da aldeia e a câmera da Fase 3 foram a base da execução.
- **Auditoria** · O arquivo Godot `c5b3723` foi consultado. A divisão entre grade, regras de alcance, fila e resolução foi reaproveitada em C++. O encontro da prisão continua reservado para os atos posteriores.
- **Identidade** · Comparação de Rávio HD-2D e 3D no mesmo trecho da aldeia, com coloração, malha, rig e quatro ações editáveis em Blender. A decisão visual permanece aberta.
- **Narrativa** · Primeiro ato jogável. As 21 conversas foram reescritas. Ivo, Amaro e Elias ligam o relato do cais à marca na saída. Menus, escolhas condicionais, diário e salvamento com duas revisões alternadas.
- **Combate** · Prova isolada de um Rastejante com grade, alcance, altura, fila, cancelamento, dano e reação no fim do turno. O combate ainda está fora da sequência narrativa.
- **Entrega Win64** · Pacote separado em `Saved/Builds/Fase4/Windows`. Em 1080p nativo, os cinco pontos amostrados com órbita ficaram entre 80,98 e 91,40 FPS médios no HD-2D e entre 80,81 e 90,43 FPS no 3D.
- **Evidências** · [Comparação e vídeos](Art/Phase4/README.md) e [relatório de testes](Art/Phase4/VALIDACAO.md).


## 28/11/2026 — Fase 3 da Aldeia Costeira

- **Ponto de partida** · A direção anterior foi aprovada. O checkpoint Git 4cb5706 guarda a primeira aldeia jogável.
- **Cidade** · Sete regiões conectadas somam 27 construções principais. A praça, o porto, o bairro residencial, a capela e o caminho de saída se ligam ao Beco e à entrada. A taverna continua visitável e recebeu mais adereços, tecido e brasas.
- **Exploração e narrativa** · Câmera orbital de 360° com zoom, recentragem, colisão e recorte localizado de telhados e paredes internas. Rávio e Ivo preservam a pixel art. A rotina dos moradores usa NavMesh. Há 21 diálogos em português sobre a vida na aldeia e os Sete, além de áudio original para a praça, o porto, a taverna e os passos.
- **Luz e desempenho** · F6 alterna tarde costeira, dia melancólico e entardecer sombrio. A é a configuração inicial. As cinco áreas amostradas ficaram entre 80,17 e 90,92 FPS médios em 1080p com escala de 100% na RTX 5060. O modo TSR de 88% atingiu 86,15 a 96,16 FPS médios e reduziu o pico amostrado de VRAM de 4.722 para 4.517 MiB.
- **Evidências** · [Capturas e vídeos da Fase 3](Art/Beco/Fase3/README.md) e [relatório de validação](Art/Beco/Fase3/VALIDACAO.md). A órbita foi auditada em sete locais e o percurso físico totalizou 138,05 m. A inspeção manual dos controles e a aprovação artística da expansão seguem em aberto. A taverna é o interior visitável. O prólogo aguarda a aprovação da cidade.



## 28/11/2026 — Primeira aldeia jogável na Unreal

- **Direção artística** · A taverna anterior foi aprovada pelo usuário como padrão-base provisório. Sua geometria foi incorporada à aldeia. A Casa do Sal, a Oficina de Redes e o salão tiveram materialização própria em Blender, com a mesma paleta de madeira, pedra e cal. A rua inclui uma praça comercial, um beco com desnível, a orla e um desembarcadouro.
- **Exploração** · O mapa inicial na Unreal passa a ser L_BecoDaCal. Rávio tem sprites próprios em quatro direções, caminhada junto à câmera, corrida e interação pelo E. Ivo acompanha no exterior. Os moradores têm rotas curtas, pausas e reações de orientação à aproximação. A taverna pode ser visitada nos dois sentidos sem recarregar o nível. A Casa do Sal e a Oficina de Redes têm interações pela rua.
- **Renderização** · Os passes compararam o ambiente frio inicial, a luz dourada mais forte e o equilíbrio final entre o sol costeiro e a iluminação localizada. O mapa usa DirectX 12, Lumen, sombras virtuais, nuvens volumétricas, materiais próprios e água animada. As figuras em Paper 2D recebem sombra e compensação de exposição.
- **Validação e revisão** · O alvo Editor Win64 Development compilou. O mapa foi executado na Unreal 5.8.4 e a entrada e saída da taverna foram verificadas no jogo. [Capturas, vídeos, fontes e autoavaliação](Art/Beco/README.md).
- **Limites observados** · O calçamento e os rochedos ainda têm leitura regular e facetada. Faltam mais planos de fundo urbanos e variação de mobília. Ivo e moradores têm animação em três quartos. As condições de desempenho fora da RTX 5060 ainda não foram avaliadas. A cidade segue em revisão artística.


## 28/11/2026 — Taverna modelo e trecho navegável do Beco da Cal

- A casa modelo recebeu galeria curva, telhado com telhas em relevo, arco modelado, caixilharia, toldo e ferragens. A rua tem desnível, rochas, vegetação, calçamento e mar animado.
- Cinco revisões de render corrigiram a exposição, a altura do toldo, a atribuição dos materiais e a borda visível do mar. A câmera de exploração recebeu um enquadramento próprio.
- [Evidências e comparação artística](Art/Tavern/README.md). A aprovação segue aberta. Interior, casa do sal, oficina de redes, Rávio, Ivo e moradores ainda estão pendentes.



## 28/11/2026 — Unreal instalada e mapa técnico validado

- **Ambiente** · Unreal Engine 5.8.4, Visual Studio Build Tools 2026, MSVC 14.52.37029, Windows SDK 10.0.26100.0 e .NET Framework SDK 4.8 instalados. Paper 2D e Python do Editor disponíveis. O instalador do MSVC sinalizou reinício pendente e a validação foi concluída sem reiniciar.
- **Compilação** · `OFilhoDePaimonEditor`, Win64 Development, concluído com sucesso. O UnrealBuildTool avisou que a versão 14.52 do MSVC é mais nova do que sua versão preferida, 14.50. A compilação e a execução passaram com a versão instalada.
- **Execução** · O Unreal Editor gerou o nível `/Game/Development/L_MovementCheck`. O jogo abriu o mapa padrão em DirectX 12 Shader Model 6 na RTX 5060 e instanciou `CoastCharacter` com `CoastGameMode`. O teste encerrou normalmente. Os logs locais ficam em `Saved/Logs/FinalBuild.txt` e `Saved/Logs/MovementDefaultPlay.log`.
- **Limite da validação** · O teste confirma inicialização, carregamento, GPU e criação do personagem. A interação manual, a animação e o acabamento do Beco da Cal ainda serão validados no mapa artístico. A galeria modelada no Blender permanece como peça para integração.


## 28/11/2026 — Migração autorizada e arquivo do Godot

- **Decisão** · A Unreal passa a ser o projeto principal. A primeira validação continua restrita ao Beco da Cal, com três casas e uma taverna. O usuário autorizou a remoção definitiva depois de confirmarmos o backup. Os arquivos da pasta Godot foram removidos. O diretório vazio permaneceu bloqueado por um processo do Windows.
- **Arquivo GitHub** · As duas branches foram verificadas com `git ls-remote`. A [revisão artística final](https://github.com/isaiasjusto/O_Filho_de_paimon/commit/c5b3723a0f6e0e523c306490455f5e56148e0ba8) inclui a última cena jogável, sprites, conceitos, materiais, editáveis Blender, licenças e fontes. Foram publicadas cinco gravações MP4 com a mesma contagem de quadros e os mesmos canais de áudio dos AVIs. A [master](https://github.com/isaiasjusto/O_Filho_de_paimon/tree/master) permanece no commit `5c05179`. Os testes do Godot retornaram `SMOKE_OK` e `PROLOGUE_OK`.
- **Armazenamento** · C: tinha 56,16 GiB livres após o arquivamento. A pasta Godot ocupava 2,48 GiB em tamanho lógico. Cerca de 1,0 GiB são candidatos a limpeza pontual, incluindo 171 MiB de cache, 420 MiB de AVIs com cópias no GitHub, 381 MiB do ZIP duplicado do Blender e cerca de 70 MiB de exportações duplicadas, cópias de desenvolvimento e backups automáticos. Depois da remoção autorizada, o Windows passou a mostrar cerca de 58,64 GiB livres, um ganho de 2,48 GiB. Os arquivos de salvamento permaneceram privados. O salvamento de campanha foi copiado com checksum para `../O_Filho_de_Paimon_Arquivo_Godot`.
- **Ferramentas preservadas** · Blender portátil 4.5 executado no destino `../Ferramentas_Paimon/blender-4.5.0-windows-x64`. Os instaladores assinados foram movidos para `../Ferramentas_Paimon/Instaladores`, fora do Godot.
- **Instalação** · Epic Games Launcher instalado e aberto. O usuário confirmou que entrou na conta. O controle da interface do Launcher ainda falha por indisponibilidade do canal nativo do computador. O volume exigido em Opções do UE 5.8 ainda não foi informado. O Windows retornou cancelamento em duas tentativas de elevação do Visual Studio Build Tools. O atalho `Instalar MSVC e SDK.cmd` inicia apenas Build Tools C++, MSVC x64 e Windows SDK 26100, sem reiniciar automaticamente.
- **Retomada** · Confirmar a estimativa do Launcher com a configuração Windows mínima e concluir a instalação autorizada. Após a elevação do MSVC, verificar com `Tools/Unreal.ps1 -Action Doctor`, compilar o alvo Editor e executar o mapa técnico. O Editor, o MSVC, o SDK e o Paper 2D ainda constam ausentes no último diagnóstico. Ainda não há execução nem capturas da Unreal.


## 28/11/2026

- **Etapa** · Preparação do ambiente e primeira direção visual de uma demonstração independente. O Godot ainda estava na pasta irmã nesta etapa.
- **Base local** · Projeto C++ Win64 voltado ao Unreal Engine 5.8, com configuração inicial de DX12, Lumen e Virtual Shadow Maps. Paper 2D, Enhanced Input e automação Python estão habilitados no descritor. Há código fonte para caminhada, corrida e seleção de flipbooks direcionais pela distância percorrida. Os flipbooks e a cena artística ainda precisam ser criados e associados no Editor.
- **Ambiente** · Blender portátil 4.5 e Git disponíveis. Auditoria local não encontrou Unreal Editor, MSVC, Windows SDK ou instalação de Paper 2D. A RTX 5060 é a referência inicial. A única unidade listada tinha cerca de 57 GiB livres. A máquina tem cerca de 15,4 GiB de RAM, abaixo da recomendação de 32 GB da Epic. [Referência de hardware da Epic](https://dev.epicgames.com/documentation/en-us/unreal-engine/hardware-and-software-specifications-for-unreal-engine)
- **Validação pendente** · A primeira compilação, criação do mapa técnico, carregamento de Paper 2D, comparação Lumen, capturas e medição de desempenho dependem do ambiente. A arte conceitual é um guia de produção. A demonstração executável e a aprovação ainda estão pendentes.
- **Retomada** · Instalar e autenticar o Epic Games Launcher, confirmar espaço no resumo do instalador, instalar o editor para Windows e o compilador e SDK correspondentes, e rodar `Tools/Unreal.ps1 -Action Doctor`. Em seguida usar `Build`, `MovementCheck` e `PlayMovementCheck`. O nível técnico é isolado do futuro mapa artístico.
- **Próximo recorte** · Criar a malha e os materiais da taverna do Beco da Cal conforme o conceito. Validar sua escala com Rávio no Editor antes de repetir a linguagem na casa do sal e na oficina de redes. A demonstração inclui Ivo, NPCs, rua costeira, água, vegetação e entrada e saída da taverna. Campanha e combate ficam para depois da aprovação.


### Evidências de preparação

- O instalador do Epic Games Launcher foi baixado e sua assinatura Authenticode é válida, emitida à Epic Games Inc. O instalador oficial foi executado após autorização posterior.
- O Blender 4.5 renderizou a galeria curva e conseguiu reimportar seu FBX em uma cena limpa. O teste encontrou 239 malhas editáveis e 25.634 faces após a exportação. [Render de Blender](Art/Gallery/Galeria_render.png)
- A galeria é a primeira peça arquitetônica. O material procedural de carvalho no .blend requer um material equivalente ou mapas assados no Unreal. Na importação, avaliar combinação em uma malha ou em módulos por janela. O render serve à revisão da peça isolada.
