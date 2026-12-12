extends RefCounted

const HOUSES := {
	"thunder":["Stormlære","Stormcraft","lightning","Lyn","8ebcff","wet","Treff gir en åpning."],
	"caustic":["Smeltekunst","Corrosion","acid","Syre","e5e369","fracture","Treff senker forsvar med 2."],
	"venom":["Giftsang","Venom Song","poison","Gift","96ce58","toxic","Treff svekker angrep med 2."],
	"sunlit":["Lysbønn","Light Prayer","holy","Hellig","ffde81","burn","Treff gir fronten 4 skjold."],
	"shade":["Gravskrift","Grave Script","death","Nekrotisk","a38aff","disease","Treff helbreder kasteren med 3 HP."],
	"iron":["Jordkunst","Earthcraft","physical","Fysisk","e5926e","bleeding","Treff gir 2 vern."],
}
const SHAPES := ["Pil","Merke","Brudd","Lenke","Bølge","Vern"]
const GRADES := ["I","II","III","IV","V","VI"]


static func schools(original: Dictionary) -> Dictionary:
	for house in HOUSES:
		var data: Array = HOUSES[house]
		var list := []
		for i in range(36):
			list.append(house+"_"+str(i))
		original[house] = {"title":data[0],"effect":data[6],"runes":list}
	return original


static func extend(out: Dictionary) -> Dictionary:
	for house in HOUSES:
		var data: Array = HOUSES[house]
		for i in range(36):
			var shape := i%6
			var grade := floori(i/6.0)
			var cost := floori(grade/2.0)
			var rank := [1,2,4,6,8,10][grade] as int
			var die := 4+grade*2
			var spell := {"title":"%s · %s %s" % [data[0],SHAPES[shape],GRADES[grade]],"school":house,"rank":rank,"kind":"attack",
				"element":data[2],"color":data[4],"die":die,"aim":0,"cost":cost}
			var rider := ""
			match shape:
				0:
					spell.aim = 2
					rider = "+2 angrep"
				1:
					spell.mark = grade+3
					rider = "Merke +%d" % spell.mark
				2:
					spell.expose = grade+1
					rider = "Forsvar −%d" % spell.expose
				3:
					spell.condition = data[5]
					rider = preload("res://game/afflictions.gd").NAMES[data[5]]+" · 2 r."
				4:
					spell.combo_bonus = 5+grade*2
					rider = "Kombinasjon +%d" % spell.combo_bonus
				5:
					spell.kind = "ward"
					spell.amount = 1+grade
					spell.barrier = 2+grade
					rider = "Vern +%d · Skjold +%d" % [spell.amount,spell.barrier]
			spell.effect = "%d resonans · %s%s" % [cost,data[3]+" 1d%d + INT · " % die if shape != 5 else "",rider]
			out[house+"_"+str(i)] = spell
	return out


static func colors(original: Dictionary) -> Dictionary:
	for house in HOUSES:
		for i in range(36):
			original[house+"_"+str(i)] = HOUSES[house][4]
	return original
