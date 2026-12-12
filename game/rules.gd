extends RefCounted
## Pathfinder 2e Remaster checks from Player Core. See docs/poc.md for attribution.

enum Degree { CRITICAL_FAILURE, FAILURE, SUCCESS, CRITICAL_SUCCESS }

const DEGREE_NAMES := [
	"kritisk feil", "mislykket", "vellykket", "kritisk suksess",
]

static func proficiency(level: int, rank: int) -> int:
	return 0 if rank == 0 else level + 2 * rank


static func degree(roll: int, modifier: int, dc: int) -> int:
	var total := roll + modifier
	var result := Degree.FAILURE
	if total >= dc + 10:
		result = Degree.CRITICAL_SUCCESS
	elif total >= dc:
		result = Degree.SUCCESS
	elif total <= dc - 10:
		result = Degree.CRITICAL_FAILURE

	if roll == 20:
		result += 1
	elif roll == 1:
		result -= 1
	return clampi(result, Degree.CRITICAL_FAILURE, Degree.CRITICAL_SUCCESS)


static func check(rng: RandomNumberGenerator, modifier: int, dc: int) -> Dictionary:
	var roll := rng.randi_range(1, 20)
	var result := degree(roll, modifier, dc)
	return {
		"degree": result,
		"log": "d20 %d %+d = %d mot %d · %s" % [
			roll, modifier, roll + modifier, dc, DEGREE_NAMES[result],
		],
	}
