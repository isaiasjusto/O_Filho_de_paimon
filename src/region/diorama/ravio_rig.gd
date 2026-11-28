extends Node3D
## Sculptural rig authored for the sprite bake. Dimensions share the actor's metre scale.

var style := "ravio"
var hips: Node3D
var torso: Node3D
var mantle: Array[Node3D] = []
var hair: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var arms: Array[Node3D] = []
var wrists: Array[Node3D] = []
var elbows: Array[Node3D] = []
var mats := {}
var round_mesh: SphereMesh
var block_mesh: BoxMesh

func _ready() -> void:
	round_mesh = SphereMesh.new()
	round_mesh.radius = 0.5
	round_mesh.height = 1.0
	round_mesh.radial_segments = 12
	round_mesh.rings = 8
	block_mesh = BoxMesh.new()
	for pair in [
		["skin","c48762"],["light","e9b487"],["blush","a06352"],["hair","3a241c"],
		["strand","674330"],["tip","885c3d"],["shirt","a37e59"],["hem","68513a"],
		["coat","803e47"],["red","a65155"],["coat_dark","4b2a35"],["gold","b18a4c"],
		["leather","5a392b"],["boot","30231f"],["sole","171b20"],["iron","5d7580"],
		["eye","342325"],["white","ebc8a0"],["glass","ffcc75"],
	]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(costume_color(pair[0], pair[1]))
		mat.roughness = 0.79
		mats[pair[0]] = mat
	mats.glass.emission_enabled = true
	mats.glass.emission = Color("ffb253")
	mats.glass.emission_energy_multiplier = 0.48
	hips = joint(self, Vector3(0, .58, 0))
	shape(hips, Vector3(0, 0.02, 0.01), Vector3(.40,.26,.27), "hem")
	torso = joint(hips, Vector3(0, .09, 0))
	shape(torso, Vector3(0,.19,.018), Vector3(.42,.43,.31), "shirt")
	shape(torso, Vector3(0,.013,.02), Vector3(.44,.093,.323), "leather")
	shape(torso, Vector3(0,.014,.185), Vector3(.12,.087,.026), "gold", true)
	shape(torso, Vector3(0,.014,.202), Vector3(.052,.049,.018), "leather", true)
	for side in [-1.0, 1.0]:
		var lapel := shape(torso, Vector3(side*.14,.30,.11), Vector3(.23,.25,.133), "coat")
		lapel.rotation.z = side * -.55
	shape(torso, Vector3(0,.325,.181), Vector3(.116,.109,.050), "gold")
	shape(torso, Vector3(0,.315,.206), Vector3(.053,.056,.019), "iron")
	var satchel := shape(torso, Vector3(-.222,.012,-.041), Vector3(.16,.21,.20), "leather")
	satchel.rotation.z = -.18
	shape(torso, Vector3(-.225,.08,.027), Vector3(.143,.094,.089), "hem")
	var strap := shape(torso, Vector3(.015,.164,.17), Vector3(.059,.35,.025), "leather", true)
	strap.rotation.z = -.70
	if style in ["ravio", "ivo"]:
		var scabbard := shape(hips, Vector3(.196,-.15,-.151), Vector3(.09,.49,.091), "leather")
		scabbard.rotation.z = .33
		shape(hips, Vector3(.118,.088,-.148), Vector3(.104,.10,.095), "iron")
	for i in 3:
		var tail := joint(torso, Vector3((i - 1)*.113,.335,-.124))
		var length := .38 if style in ["fisher", "vendor", "host"] else .55 if style == "prior" else .48
		var cloth := shape(tail, Vector3(0,-length*.46,-.045), Vector3(.173,length,.090), "coat_dark" if i == 1 else "coat")
		cloth.rotation.x = .17
		shape(tail, Vector3(0,-length*.88,-.09), Vector3(.142,.076,.10), "red")
		mantle.append(tail)
	if style in ["vendor","host"]:
		shape(torso, Vector3(0,.20,.168), Vector3(.28,.28,.067), "red")
		shape(hips, Vector3(0,-.092,.123), Vector3(.34,.36,.088), "red")
	var head := joint(torso, Vector3(0,.57,.016))
	shape(head, Vector3(0,0,.011), Vector3(.53,.53,.476), "skin")
	shape(head, Vector3(0,-.081,.082), Vector3(.40,.345,.357), "light")
	shape(head, Vector3(0,.081,-.037), Vector3(.589,.494,.524), "hair")
	shape(head, Vector3(0,.157,-.064), Vector3(.598,.415,.501), "hair")
	for sign_x in [-1.0, 1.0]:
		shape(head, Vector3(sign_x*.252,-.031,.051), Vector3(.10,.123,.095), "skin")
		shape(head, Vector3(sign_x*.112,-.050,.226), Vector3(.087,.063,.029), "eye")
		shape(head, Vector3(sign_x*.109,-.040,.242), Vector3(.030,.032,.012), "white")
		shape(head, Vector3(sign_x*.190,-.104,.178), Vector3(.094,.047,.023), "blush")
		var brow := shape(head, Vector3(sign_x*.114,.008,.223), Vector3(.100,.027,.025), "hair")
		brow.rotation.z = sign_x * .18
	shape(head, Vector3(0,-.107,.244), Vector3(.078,.072,.065), "skin")
	shape(head, Vector3(.010,-.167,.222), Vector3(.074,.018,.016), "blush")
	for i in range(9):
		var x := (i - 4.0) * .055
		var lock := joint(head, Vector3(x,.237,.101 + cos(i*.73)*.065))
		var strand := shape(lock, Vector3(.023,-.044,.008), Vector3(.137,.294 - .012*(i%4),.145), "strand" if i%3 else "tip")
		strand.rotation.z = -.36 + i * .078
		strand.rotation.x = -.28
		hair.append(lock)
	for i in 6:
		var a := i*TAU/6
		var tuft := shape(head, Vector3(sin(a)*.21,.244 + .047*(i%2),cos(a)*.19 - .045), Vector3(.23,.218,.194), "hair" if i%3 else "strand")
		tuft.rotation.z = a
	if style in ["fisher", "host", "worker"]:
		shape(head, Vector3(0,-.15,.160), Vector3(.35,.20,.22), "hair")
		shape(head, Vector3(0,.18,.021), Vector3(.63,.11,.51), "coat_dark")
		shape(head, Vector3(0,.243,-.04), Vector3(.58,.24,.41), "coat")
	if style == "prior":
		shape(head, Vector3(0,.23,-.08), Vector3(.643,.47,.50), "coat")
		shape(head, Vector3(0,.08,-.187), Vector3(.57,.60,.32), "coat_dark")
	if style == "vendor":
		shape(head, Vector3(0,.19,-.13), Vector3(.64,.37,.42), "red")
		shape(head, Vector3(.14,-.22,-.16), Vector3(.29,.33,.26), "coat")
	for i in 2:
		var thigh := shape(self, Vector3.ZERO, Vector3(.154,1,.166), "hem")
		var calf := shape(self, Vector3.ZERO, Vector3(.128,1,.134), "boot")
		var foot := joint(self, Vector3.ZERO)
		shape(foot, Vector3(0,.06,.052), Vector3(.147,.144,.249), "leather")
		shape(foot, Vector3(0,.017,.056), Vector3(.151,.065,.253), "sole")
		shape(foot, Vector3(0,.111,.003), Vector3(.137,.177,.160), "boot")
		thighs.append(thigh)
		shins.append(calf)
		boots.append(foot)
		var sleeve := shape(self, Vector3.ZERO, Vector3(.137,1,.142), "shirt")
		var cuff := shape(self, Vector3.ZERO, Vector3(.116,1,.125), "hem")
		var hand := joint(self, Vector3.ZERO)
		shape(hand, Vector3(0,-.01,0), Vector3(.105,.117,.115), "skin")
		arms.append(sleeve)
		elbows.append(cuff)
		wrists.append(hand)
		if i == 0:
			if style == "ravio":
				lantern(hand)
			elif style in ["vendor","fisher","worker"]:
				for band in 3:
					shape(hand, Vector3(0,-.23 + band*.065,.025), Vector3(.23 + band*.029,.074,.20 + band*.029), "leather" if band % 2 == 0 else "gold")
				shape(hand, Vector3(0,-.055,.025), Vector3(.10,.16,.04), "hem")
	pose(0.0, "idle")

func costume_color(key: String, fallback: String) -> String:
	var wardrobe := {
		"ivo": {"coat":"294750", "red":"779da0", "coat_dark":"172b32", "shirt":"637979", "hair":"302c2d", "strand":"5a5150", "tip":"766960"},
		"prior": {"coat":"c7b497", "red":"963f30", "coat_dark":"6a605b", "shirt":"92846f", "hair":"aba898", "strand":"c9bd9f", "tip":"d8cbaf"},
		"fisher": {"coat":"567076", "coat_dark":"344140", "red":"9a8264", "shirt":"9a8867", "hair":"4b423d"},
		"vendor": {"coat":"70415a", "coat_dark":"483247", "red":"c69459", "shirt":"875054", "hair":"362730"},
		"worker": {"coat":"8c603a", "coat_dark":"493d39", "red":"c0a063", "shirt":"777e55", "skin":"a56c50", "light":"d39870"},
		"mariner": {"coat":"496655", "coat_dark":"294333", "red":"ad9154", "shirt":"688070", "hair":"572c20"},
		"host": {"coat":"594758", "coat_dark":"392934", "red":"cdb891", "shirt":"8c716c", "hair":"635042"},
	}
	return wardrobe.get(style, {}).get(key, fallback)

func joint(host: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	host.add_child(node)
	node.position = at
	return node

func shape(host: Node3D, at: Vector3, dimensions: Vector3, color: String, angular := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = block_mesh if angular else round_mesh
	node.material_override = mats[color]
	host.add_child(node)
	node.position = at
	node.scale = dimensions
	return node

func lantern(hand: Node3D) -> void:
	shape(hand, Vector3(0,-.149,.025), Vector3(.119,.165,.113), "glass", true)
	for y in [-.237,-.061]:
		shape(hand, Vector3(0,y,.025), Vector3(.155,.033,.154), "iron", true)
	for x in [-.062,.062]:
		for z in [-.038,.087]:
			shape(hand, Vector3(x,-.145,z), Vector3(.019,.184,.019), "bronze" if mats.has("bronze") else "gold", true)

func limb(node: Node3D, from: Vector3, to: Vector3) -> void:
	var width := node.scale.x
	var depth := node.scale.z
	var y := from.direction_to(to)
	var x := y.cross(Vector3.BACK).normalized()
	if x.length_squared() < 0.08: x = Vector3.RIGHT
	var z := x.cross(y).normalized()
	node.transform = Transform3D(Basis(x * width, y * (from.distance_to(to) + .089), z * depth), from.lerp(to,.50))

func pose(t: float, gait: String) -> void:
	var active := gait != "idle"
	var sprint := gait == "run"
	var stride := 1.69 if sprint else 1.20
	var stance := 0.48 if sprint else 0.62
	var swing := sin(TAU * t) if active else sin(TAU * t) * .10
	var bob := (1.0 - cos(TAU * t * 2)) * (.024 if sprint else .013) if active else sin(TAU*t)*.009
	hips.position = Vector3(swing * .017, (.540 if sprint else .563) + bob, bob*.22)
	torso.rotation = Vector3(.19 if sprint else .075 if active else .0, swing * -.10, swing*.042)
	for i in 2:
		var k := fposmod(t + .5*i,1.0)
		var side := -1.0 if i == 0 else 1.0
		var height := 0.0
		var stride_z := side * .021
		if active:
			var sweep := stride * stance
			if k < stance: stride_z = sweep * .5 - stride*k
			else:
				var p := (k-stance)/(1.0-stance)
				stride_z = lerpf(-sweep*.5,sweep*.5,smoothstep(0.0,1.0,p))
				height = sin(p*PI)*(.245 if sprint else .144)
		var ankle := Vector3(side*.126, .091 + height, stride_z)
		var origin := Vector3(side*.113, hips.position.y, hips.position.z)
		var middle := origin.lerp(ankle,.53) + Vector3(side*.008,0,.064+height*.38)
		limb(thighs[i],origin,middle)
		limb(shins[i],middle,ankle)
		boots[i].position = ankle - Vector3.UP*.09
		boots[i].rotation.x = sin(k*TAU)*height*1.45
		var shoulder := Vector3(side*.247,hips.position.y+.396,-.013)
		var arm := swing * side * (.245 if sprint else .162)
		var elbow := shoulder + Vector3(side*.028,-.153,arm*.60)
		var palm := elbow + Vector3(side*.043,-.137,arm*.66 + (.051 if i==0 else .0))
		limb(arms[i],shoulder,elbow)
		limb(elbows[i],elbow,palm)
		wrists[i].position = palm
		wrists[i].rotation.x = arm*.55
	for i in mantle.size():
		mantle[i].rotation = Vector3((.47 if sprint else .20 if active else .03) + sin(TAU*t+i*.66)*.12, swing*.09, swing*.12)
	for i in hair.size():
		hair[i].rotation.x = sin(TAU*t + i*.45)*(.10 if sprint else .055)
