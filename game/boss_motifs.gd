extends RefCounted

# Key by encounter name, since several bosses share a model. Draw in the
# current effects mesh so changing room or seeking never leaves emitters.
const COLORS := {
	"Slaggkongen":"ff6b24", "Rotgnageren":"e5ae56", "Den edløse":"baaaff",
	"Malmeteren":"ffbc68", "Myrdronningen":"aae7d3", "Fogden uten ansikt":"ff5058",
	"Saltvokteren":"a7e7ff", "Fjærtyven":"49eddc", "Den døve klokkeren":"ffe67d",
	"Askefyrsten":"ff8957", "Rotkongen":"9cdc70", "Vokteren av natten":"b7b7ff",
}


static func mode(event: Dictionary) -> String:
	if event.has("phase"):
		return "phase"
	if event.get("cast_interrupted",false) or event.get("silenced",false):
		return ""
	if event.has("telegraph"):
		return "warning"
	if event.get("cue") == "enemy_attack" or (event.get("cue") == "hazard" and event.has("special")):
		return "strike"
	return ""


static func draw(fx: Node3D, boss: String, event: Dictionary, t: float, hero: Vector3, foe: Vector3) -> void:
	if not COLORS.has(boss):
		return
	var action := mode(event)
	if action.is_empty():
		return
	# A phase change belongs to the hit that caused it, not its windup.
	if action == "phase":
		t -= .34
		if t < 0:
			return
	var tint := Color(COLORS[boss])
	var wind := smoothstep(0.,.34 if action == "strike" else .66,t)
	var release := smoothstep(.34,.92,t) if action == "strike" else 0.
	var strength := (.26+.74*wind)*(1.-release)
	var forward := (hero - foe).slide(Vector3.UP).normalized()
	if forward.is_zero_approx():
		forward = Vector3.LEFT
	var side := forward.cross(Vector3.UP)
	var foot := foe + Vector3.UP*.08
	var chest := foot + Vector3.UP*1.10 + forward*.47
	var hit: bool = action == "strike" and event.get("damage",0) > 0
	var end := hero+Vector3.UP*.76 if hit else chest+forward*.32
	match boss:
		"Slaggkongen":
			# Cracks work down to the floor, followed by a low slag spray.
			for i: int in [-1,1]:
				var elbow := chest+side*.43*i+Vector3.UP*.18
				var wrist := elbow+side*.16*i-Vector3.UP*.42*wind
				fx._line(chest,elbow,.032,tint,strength)
				fx._line(elbow,wrist,.043,tint,strength)
				fx._flare(wrist,.31,tint,strength)
			if hit and release > 0.:
				for i in range(10):
					var p: Vector3 = hero+fx._angle(2.4*i)*release*(.7+.35*sin(i*4.))
					p.y += .08+.32*sin(PI*release)
					fx._flare(p,.13,tint,strength)
		"Rotgnageren":
			for i in range(9):
				var p := foot+side*sin(i*3.8)*.32+forward*(.62-wind*(.55+.085*i))
				var q := p+Vector3.UP*(.11+.24*absf(sin(i*4.)))*sin(wind*PI)
				fx._line(q,q+side*.045-forward*.14,.035,tint,strength)
		"Den edløse":
			for i in range(-4,5):
				var p := chest+side*i*(.16+release*.12)-Vector3.UP*(1.-absf(i*.25))*(.36*(1.-wind)+release)
				_oval(fx,p,side*(.12 if i%2 else .06),Vector3.UP*.076,tint,strength)
		"Malmeteren":
			for i: int in [-1,1]:
				var p := foot+side*(.93-.59*wind+.47*release)*i+forward*.57+Vector3.UP*.59
				for direction: int in [-1,1]:
					var q := p+forward*.27+Vector3.UP*.21*direction
					fx._line(p,q,.06,tint,strength)
					fx._line(q,p-side*.28*i+forward*.37,.032,tint,strength)
				fx._flare(p+forward*.33,.31,tint,strength*wind)
		"Myrdronningen":
			var knot := chest-Vector3.UP*.53+forward*wind*.52
			for i in range(7):
				var edge: Vector3 = foot+fx._angle(i*TAU/7.)*(1.23+release*.48)
				fx._line(edge,knot,.012,tint,strength)
				var next: Vector3 = foot+fx._angle((i+1)*TAU/7.)*(1.23+release*.48)
				for u in [.31,.66]:
					fx._line(edge.lerp(knot,u),next.lerp(knot,u),.009,tint,strength*.69)
		"Fogden uten ansikt":
			var seal := (chest+Vector3.UP*.49).lerp(end,wind if action == "strike" else .0)
			var radius := .16+.24*wind+.15*release
			_oval(fx,seal,side*radius,Vector3.UP*radius,tint,strength)
			for i in range(3):
				var a := PI*2./3.*i+t
				fx._line(seal,seal+(side*sin(a)+Vector3.UP*cos(a))*radius,.034,tint,strength)
		"Saltvokteren":
			for i in range(12):
				var p: Vector3 = foot+fx._angle(2.4*i)*(.81+.43*release)
				var tip := p+Vector3.UP*(.53+.34*sin(i*4.))*wind*(1.-release)
				fx._line(p+side*.09,tip,.044,tint,strength)
				fx._line(p-side*.09,tip,.017,Color.WHITE,strength)
		"Fjærtyven":
			for i in range(8):
				var axis: Vector3 = fx._angle(i*TAU/8.+t*5.)
				var p := foot+axis*(.71+.33*wind)+Vector3.UP*(.17+.65*wind)
				var stem := axis.cross(Vector3.UP)*.24+Vector3.UP*.23
				fx._line(p,p+stem,.014,Color.WHITE,strength)
				fx._line(p+stem*.23,p+stem*.84+axis*.058,.047,tint,strength)
		"Den døve klokkeren":
			var pivot := chest+Vector3.UP*.56
			var bob := chest-Vector3.UP*.27+side*.57*sin((wind-.5)*PI)
			fx._line(pivot,bob,.032,tint,strength)
			fx._flare(bob,.3,tint,strength)
			for i in range(3):
				var r := .14+i*.15+release*.39
				_oval(fx,bob.lerp(end,wind*.83)+forward*.11*i,side*r,Vector3.UP*r,tint,strength)
		"Askefyrsten":
			for i in range(18):
				var u := fposmod(t+i*.23,1.)
				var p: Vector3 = foot+fx._angle(TAU*u+i)*(.59-.34*wind)+Vector3.UP*(.12+u*1.67)*(1.-release)
				fx._line(p,p+Vector3.UP*.11,.022,tint,strength)
				fx._flare(p,.14,tint,strength*.71)
		"Rotkongen":
			for i in range(5):
				var p := foot
				for j in range(1,8):
					var u := j/7.
					var q: Vector3 = foot+fx._angle(i*TAU/5.+wind*u*1.36)*u*(1.29-.51*wind+release*.61)
					q.y += sin(u*PI)*.27
					fx._line(p,q,.06-.045*u,tint,strength)
					p = q
		"Vokteren av natten":
			var center := chest+Vector3.UP*.59-forward*.65
			var radius := .77-.29*wind+.29*release
			var prev := center+Vector3.UP*radius
			for i in range(1,25):
				var a := i*PI/24.
				var p := center+(side*sin(a)+Vector3.UP*cos(a))*radius
				fx._line(prev,p,.012+.085*sin(a),tint,strength)
				prev = p
			fx._flare(center,.37,tint,strength*(1.-wind))


static func _oval(fx: Node3D, at: Vector3, right: Vector3, up: Vector3, color: Color, opacity: float) -> void:
	var prev := at+right
	for i in range(1,13):
		var a := i*TAU/12.
		var p := at+right*cos(a)+up*sin(a)
		fx._line(prev,p,.018,color,opacity)
		prev = p
