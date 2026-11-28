# O Filho de Paimon · Unreal Engine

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
