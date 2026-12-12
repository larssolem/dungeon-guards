extends RefCounted

# Draw into CombatEffects' existing mesh. No extra nodes or persistent timers.
const SUN := Color("#ffca52")
const BLUE := Color("#73ddff")
const MINT := Color("#65ffb2")
const VIOLET := Color("#c18cff")
const RED := Color("#ff6055")
const LIME := Color("#afff58")
const UP := Vector3.UP
static var _orders := preload("res://game/prestige.gd").CLASSES.keys()


static func _ally(i: int, party: Array, lead: int, hero: Vector3) -> Vector3:
	return party[i].position if i >= 0 and i < party.size() and i != lead else hero


static func _star(fx, p: Vector3, size: float, tint: Color, angle: float, points := 5) -> void:
	var last: Vector3 = p+fx._angle(angle)*size
	for i in range(1,points*2+1):
		var next: Vector3 = p+fx._angle(angle+PI*i/points)*size*(1. if i%2==0 else .42)
		fx._line(last,next,.018,tint)
		last = next


static func _paw(fx, p: Vector3, dir: Vector3, size: float) -> void:
	fx._flare(p,size,SUN)
	for i in range(-1,2):
		fx._flare(p+dir.rotated(UP,i*.79)*size*.92,size*.46,SUN)


static func _flag(fx, p: Vector3, side: Vector3, height: float) -> void:
	var top := p+UP*height
	fx._line(p,top,.018,SUN)
	fx._line(top,top+side*.48-UP*.12,.05,RED)
	fx._line(top-UP*.36,top+side*.48-UP*.12,.04,SUN)


static func _passives(fx, e: Dictionary, t: float, hero: Vector3, foe: Vector3, party: Array, lead: int) -> void:
	var side: Vector3 = fx._eye.cross(UP).normalized()
	var u := smoothstep(.22,.8,t)
	for id in e.get("gifts",[]):
		if not id.begins_with("prestige_"):
			continue
		# A smaller rank seal appears only for the earned perk in the hit log.
		var rank := int(id.get_slice("_",2))
		var kind: String = id.get_slice("_",1)
		var index := _orders.find(kind)
		if index >= 0:
			var p: Vector3 = hero+UP*(.12+u*.32+rank*.07)
			var tint := Color.from_hsv(float(index%5)/5.,.57,1.)
			_star(fx,p,.39+.22*u,tint,t,3+floori(index/5.))
			for i in (index%5+1):
				var axis: Vector3 = fx._angle(i*TAU/(index%5+1)+2.*t)
				fx._flare(p+axis*(.48+.2*u),.13,tint)
	if e.has("oath_protected"):
		var protected := _ally(e.oath_protected,party,lead,hero)
		fx._line(protected+UP*.65,hero+UP*.65,.024,BLUE)
		fx._ward(hero,SUN,t)
	if e.has("pathmaker"):
		for signum in [-1,1]:
			fx._line(foe+UP*.53,foe+side*signum*u+UP*.15,.041,SUN)
	if e.has("rebate"):
		_star(fx,hero+UP*(.11+u*1.2),.38,BLUE,t*4.,3)
	for i in e.get("spring_guard",[]):
		fx._ward(_ally(i,party,lead,hero),MINT,t)
	for i in e.get("conductors",[]):
		_flag(fx,_ally(i,party,lead,hero)+side*.53,side,1.8-u*.44)
	if e.has("tracker"):
		_paw(fx,foe+UP*.08,side,.29)
	if e.has("chorus_from"):
		var singer := _ally(e.chorus_from,party,lead,hero)
		var point := singer.lerp(hero,u)+UP*(1.+.6*sin(u*PI))
		fx._flare(point,.19,SUN)
		fx._line(point,point+UP*.34,.021,SUN)
	if e.get("extra") == "Blødning" and e.get("damage",0) > 0:
		for i in 3:
			fx._flare(foe+UP*(.9-.82*u)+side*(i-1)*.17,.17,RED)


static func draw(fx, event: Dictionary, t: float, hero: Vector3, foe: Vector3, party: Array, lead: int) -> void:
	if t < 0. or t >= 1.12:
		return
	_passives(fx,event,t,hero,foe,party,lead)
	var key: String = event.get("discipline","")
	var move: String = event.get("move","")
	if move.begins_with("ascend_"):
		key = move.trim_prefix("ascend_")
	if key.is_empty():
		return
	var aim := (foe-hero).slide(UP).normalized()
	if aim.is_zero_approx():
		aim = Vector3.RIGHT
	var side := aim.cross(UP)
	var right: Vector3 = fx._eye.cross(UP).normalized()
	var hand := hero+UP*1.04+aim*.44
	var floor_at := hero+UP*.09
	var base := foe+UP*.09
	var hit := foe+UP*.77
	var ready := smoothstep(0.,.34,t)
	var u := smoothstep(.34,.94,t)
	var pulse := sin(PI*u)
	var hp: Array = event.get("party_hp",[])
	match key:
		"fighter":
			var p: Vector3 = hand.lerp(hit,ready)
			fx._line(p-aim*.41,p,.046,SUN)
			if t >= .34 and event.get("damage",0) > 0:
				for i in 3:
					var end := hit+right*(i-1)*.53+UP*(.44 if i==1 else -.45)
					var kink := hit.lerp(end,.48)+right*.14
					fx._line(hit,kink,.027,SUN)
					fx._line(kink,end,.019,SUN)
		"rogue":
			var p: Vector3 = floor_at.lerp(base,ready)
			fx._circle(p+UP*(.5-.44*u),.82-.56*u,VIOLET,t*6.)
			fx._line(hand,p,.016,VIOLET)
		"warden":
			for signum in [-1,1]:
				var last := floor_at
				for j in range(1,15):
					var a := PI*j/14.
					var p: Vector3 = floor_at+right*signum*sin(a)*(.92-.38*ready)+UP*(1.-cos(a))*.89
					fx._line(last,p,.03,BLUE)
					last = p
		"medic":
			var p: Vector3 = _ally(event.get("target",lead),party,lead,hero)+UP*.13
			for i in 2:
				fx._circle(p+UP*i*.09,.26+.61*absf(sin(t*6.+i*.6)),MINT,t)
		"runecaster":
			for i in 5:
				var axis: Vector3 = fx._angle(TAU*i/5.)
				var p: Vector3 = hit+axis*.52+(UP*2.5-aim*.54)*(1.-smoothstep(.05*i,.34+.07*i,t))
				_star(fx,p,.21,BLUE,t*4.)
				fx._line(p,p+UP*.41,.016,VIOLET,1.-u)
		"ranger":
			for i in 3:
				var p: Vector3 = hand+aim*(.16+i*.23)*ready+UP*(.25+u*.36)
				fx._line(p-side*.15,p+aim*.14,.019,MINT)
				fx._line(p+side*.15,p+aim*.14,.019,MINT)
		"skald":
			for i in hp.size():
				if hp[i] > 0:
					var center := floor_at.lerp(_ally(i,party,lead,hero)+UP*.11,ready)
					fx._circle(center+UP*u*.62,.3+.3*u,SUN,t)
		"alchemist":
			for i in 12:
				var p: Vector3 = hand.lerp(base,ready)+fx._angle(2.4*i+t)*(.19+u*.67)+UP*(.22+.14*sin(i+t*7.))
				fx._flare(p,.38+u*.28,LIME,.49)
		"barbarian":
			var scale := minf(1.55,.91+event.get("rage_spent",0)*.045)
			for i in 13:
				var axis: Vector3 = fx._angle(TAU*i/13.)
				var p: Vector3 = base+axis*(.25+u*scale)+UP*.43*pulse
				fx._line(p,p+axis*.24,.034,RED)
				fx._flare(p,.24,SUN,.46)
		"druid":
			for i in 17:
				var p: Vector3 = base+fx._angle(2.4*i)*(.23+i*.049)+UP*fposmod(1.8-3.7*t+.41*i,1.8)
				fx._line(p,p+UP*.29-side*.05,.014,BLUE)
			fx._circle(base,.72*u+.28,BLUE,t)
		"paladin":
			var ally := _ally(event.get("sun_guard",lead),party,lead,hero)
			var p: Vector3 = hand.lerp(hit,ready).lerp(ally+UP*.91,u)
			_star(fx,p,.45,SUN,t*3.,8)
			if t >= .34:
				fx._ward(ally,SUN,t-.34)
		"monk":
			var p: Vector3 = hand.lerp(hit,smoothstep(.25,.34,t))
			for i in 20:
				var angle := TAU*i/20.
				var a := p+(side*cos(angle)+UP*sin(angle))*(.12+.47*u)
				var b := p+(side*cos(angle+TAU/20.)+UP*sin(angle+TAU/20.))*(.12+.47*u)
				fx._line(a,b,.017,MINT)
		"necromancer":
			for i in 8:
				var axis: Vector3 = fx._angle(i*PI*.25-t*4.)
				var p: Vector3 = hand+axis*(.91-.77*ready)+UP*(u-.53)
				fx._line(p,p+axis*.12+UP*.29,.034,Color.WHEAT)
				fx._flare(p,.21,VIOLET)
		"sorcerer":
			for signum in [-1,1]:
				var p: Vector3 = hand+side*(1.-ready)*signum
				fx._line(p,p+UP*.27,.023,BLUE)
				fx._flare(p,.28,VIOLET)
			fx._beam(hand,hit,VIOLET,t,true)
		"inquisitor":
			_star(fx,base,.72,SUN,PI*.25,4)
			for signum in [-1,1]:
				var p: Vector3 = hit+right*signum*.44*u
				fx._line(p+UP*.55,p-UP*.55,.034,SUN)
		"inventor":
			var p: Vector3 = floor_at+aim*.52
			for i in 10:
				var axis: Vector3 = fx._angle(i*TAU/10.+t*4.)
				fx._line(p+axis*.33,p+axis*.51,.045,SUN)
			fx._circle(p,.36,SUN,t)
		"medium":
			for i in 3:
				fx._circle(floor_at+UP*(i*.24+t),.65-.11*i,MINT,t+i)
			for i in 5:
				fx._flare(floor_at+fx._angle(i*1.26+t*3.)*.41+UP*1.42*t,.22,MINT)
		"oathkeeper":
			var p: Vector3 = hero+UP*.95
			for j in 6:
				var a := TAU*j/6.+PI*.5
				var b := a+TAU/6.
				var x := p+(right*cos(a)+UP*sin(a))*(.88-.23*ready)
				var y := p+(right*cos(b)+UP*sin(b))*(.88-.23*ready)
				fx._line(x,x.lerp(y,ready),.031,BLUE)
				fx._flare(x,.16,SUN)
		"harrier":
			for j in range(-1,2):
				var p: Vector3 = hit+right*(.19*j-.35)+UP*.52
				fx._line(p,p+(right*.7-UP)*ready,.034,LIME)
		"astronomer":
			for i in 3:
				var a: Vector3 = hand+UP*.79+fx._angle(t+TAU*i/3.)*.54
				var b: Vector3 = hand+UP*.79+fx._angle(t+TAU*(i+1)/3.)*.54
				fx._flare(a,.25,SUN)
				fx._line(a,a.lerp(b,ready),.016,BLUE)
			fx._beam(hand+UP*.79,hit,BLUE,t,true)
		"wellspring":
			var p: Vector3 = _ally(event.get("raised",lead),party,lead,hero)
			for i in 8:
				var dir: Vector3 = fx._angle(TAU*i/8.)
				for j in 6:
					var k := j/6.*ready
					var n := (j+1)/6.*ready
					fx._line(p+dir*.62*k+UP*(.13+sin(PI*k)*1.24),p+dir*.62*n+UP*(.13+sin(PI*n)*1.24),.016,MINT)
		"pathmaker":
			for signum in [-1,1]:
				var p: Vector3 = floor_at+side*signum*.51
				fx._line(p,p.lerp(base,ready),.032,SUN)
				fx._line(p,p+UP*u,.024,BLUE)
		"marshal":
			_flag(fx,base-aim*.41,right,2.35-.88*ready)
		"caller":
			for i in 3:
				_paw(fx,floor_at+aim*(.5+i*.33)*ready+side*(.18 if i%2 else -.18),aim,.21)
		"blood":
			for i in 7:
				var p: Vector3 = hand.lerp(hit,ready)+fx._angle(TAU*i/7.+t*5.)*.32+UP*(sin(PI*ready)*.54-u*.42)
				fx._flare(p,.2,RED)
				fx._line(p,p+UP*.16,.023,RED)
		"dragon":
			for signum in [-1,1]:
				var wing: Vector3 = hero+UP*1.29-aim*.24
				var top: Vector3 = wing+right*signum*(.26+.77*ready)+UP*(.78-.47*u)
				fx._line(wing,top,.039,RED)
				for i in 5:
					var tip: Vector3 = top+right*signum*(.71-.12*i)*ready-UP*(.22+.19*i)
					fx._line(top,tip,.025,SUN)
					fx._line(tip,wing,.012,RED,.61)
		"binder":
			var second: Color = {"ward":BLUE,"heal":MINT,"attack":RED}.get(event.get("weave",""),SUN)
			var first := Color(fx.ELEMENTS.get(event.get("damage_type",""),"bf99ff"))
			for signum in [-1,1]:
				var p: Vector3 = hand.lerp(hit,ready)+right*signum*(.44-.29*ready)
				_star(fx,p,.34,first if signum==1 else second,t*signum*4.,4)
		"deathknight":
			fx._beam(hand,hit,VIOLET,t,false)
			if event.has("ascend_healed") and t >= .34:
				var p: Vector3 = hit.lerp(hand,u)+UP*.52*pulse
				fx._line(hit,p,.019,RED)
				fx._flare(p,.22,MINT)
		"time":
			var p: Vector3 = _ally(event.get("next_ally",lead),party,lead,hero)+UP*.12
			fx._circle(p,.61,SUN,t,true)
			fx._line(p,p+fx._angle(-TAU*t)*.54,.027,BLUE)
			fx._line(p,p+fx._angle(-PI*t)*.34,.022,SUN)
		"herald":
			_star(fx,base,.71,SUN,t*1.5,8)
			for i in event.get("ascend_healed",{}):
				if t >= .34:
					fx._beam(hit,_ally(i,party,lead,hero)+UP*.65,SUN,t-.34,false)
		"stormlord":
			fx._beam(hit+UP*2.4,hit,BLUE,t,true)
			for j in (9 if event.get("wet_bonus",0)>0 else 3):
				var p: Vector3 = hit+fx._angle(TAU*j/9.)*(.27+.62*u)
				fx._line(p,p+UP*.49,.022,BLUE)
				fx._flare(p,.19,BLUE)
		"venomist":
			for i in 7:
				var axis: Vector3 = fx._angle(TAU*i/7.)
				var p: Vector3 = base+axis*.58
				fx._line(base,p,.017,LIME)
				fx._flare(p+UP*fposmod(.46*i+1.48*t,1.54),.23,LIME)
		"iceheart":
			for i in range(-3,4):
				var p: Vector3 = hit-aim*(1.-.54*ready)+right*.16*i
				fx._line(p-UP*.32,p+UP*(.59-.09*absi(i)),.039,BLUE)
		"oracle":
			fx._ward(hero,BLUE,t)
			if event.has("cast_interrupted"):
				for signum in [-1,1]:
					for i in 12:
						var a := i*PI/12.
						var b := (i+1)*PI/12.
						var p: Vector3 = hit+UP*.54
						var h: Vector3 = UP*.28*(1.-ready)*signum
						fx._line(p+right*.59*cos(a)+h*sin(a),p+right*.59*cos(b)+h*sin(b),.025,SUN)
		"pilgrim":
			var p: Vector3 = _ally(event.get("raised",lead),party,lead,hero)+UP*.08
			for i in 6:
				var at := floor_at.lerp(p,ready*i/5.)+side*(.11 if i%2==0 else -.11)
				fx._line(at,at+aim*.17,.052,SUN)
			fx._circle(p,.64*ready+.14,MINT,t)
		"sentinelstar":
			_star(fx,floor_at+UP*u*.49,1.24-.61*ready,BLUE,t)
			fx._ward(hero,VIOLET,t)
		"glass":
			for i in 8:
				var angle := i*TAU/8.
				var dir := right*cos(angle)+UP*sin(angle)
				var p: Vector3 = hit+dir*(.46+u*.49)
				fx._line(p,p+dir*.22+right*.12,.022,LIME)
				fx._line(p,p+dir*.22-right*.12,.018,BLUE)
	for i in event.get("ascend_healed",{}):
		fx._heal(_ally(i,party,lead,hero),MINT,t,event.ascend_healed[i])
