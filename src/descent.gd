extends RefCounted

const MAPS := {
	"lighthouse": ["lighthouse", "Entrada abandonada", "Descida pelos corredores", "corridors", "Rávio — Até aqui, as correntes pareciam presas às paredes. Agora parecem puxar para baixo."],
	"corridors": ["corridors", "Corredores e escadarias", "Descer para as criptas", "crawl", "Rávio — Acho que ouvi alguma coisa roendo ferro."],
	"crypt": ["crypt", "Criptas · Altar angelical", "Passar pelo altar", "watch", "Inscrição — Enquanto o prisioneiro sofrer, a luz permanecerá acesa."],
	"prison": ["prison", "Salões de aprisionamento", "Abrir a cela interior", "bind", "Rávio — Essas coisas não o protegem. Precisam que ele continue aqui."],
	"threshold": ["prison", "Vestíbulo da câmara", "Romper o último selo", "seal_fight", "Rávio — Os anjos fizeram a prisão. O que vive aqui aprendeu a querer mantê-la."],
}
const FIGHTS := {
	"woods_trial": ["region_forest", "Emboscada no bosque", "chapel_ruins", "Espíritos tomaram a estrada. Derrube as criaturas para seguir à capela.", ["crawler", "crawler"]],
	"crawl": ["corridors", "Corredor dos Rastejantes", "crypt", "Selecione Rávio, escolha Mover e planeje um Corte simples. Use Executar para ver a sequência.", ["crawler", "crawler"]],
	"watch": ["crypt", "Criptas do Vigia", "prison", "O Vigia ataca de longe. Use Guarda ou Esquiva ao se aproximar. A Estocada alcança duas casas.", ["watcher", "crawler"]],
	"bind": ["prison", "Farsa do Vício", "threshold", "A lanterna enfraquece criaturas de sombra. A Farsa prende seus pés e ataca ao redor do alvo.", ["binder", "crawler"]],
	"seal_fight": ["prison", "Eco do Selo", "chamber", "Saia do desenho vermelho antes de encerrar o turno. O Eco encurta o intervalo entre golpes quando ferido.", ["boss"]],
	"combat": ["chamber", "A última vigília", "epilogue", "Selecione o Filho de Paimon e manifeste o Abismo. Rávio continua a lutar com ferro e luz.", ["warden", "warden"]],
}
const CHECKPOINTS := ["intro", "village", "pilgrim_road", "hanged_woods", "woods_trial", "chapel_ruins", "gorge", "tower_gate", "lighthouse", "corridors", "crawl", "crypt", "watch", "prison", "bind", "threshold", "seal_fight", "chamber", "combat", "epilogue"]
