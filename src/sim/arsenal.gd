extends RefCounted
## The slot order is part of the career format. A rank of zero is locked.
## Distances on the HUD are metres. Simulation distances are five metres/unit.
enum Slot { STREAM, PRISM, NOVA }
const START := [1, 0, 0]
const TITLES := ["星流", "棱镜", "日冕"]
const TYPES := ["连续脉冲", "跃迁光束", "星核爆发"]
const COLORS := [Color("53edff"), Color("c490ff"), Color("ff9d45")]
const NOTES := ["弹道会追随目标，适合追击和中距离缠斗。", "瞬间命中，双倍削盾。半数伤害会跳至 170 米内另一架敌机。", "单发伤害高。命中后波及 110 米内的敌机，伤害减半。"]
const VOLUMES := [0.0335, 0.092, 0.28]
const INTERVALS := [6, 12, 36]
const DISTANCES := [1100, 700, 1550]
const VALUES := [[2, 3, 4], [4, 6, 8], [15, 21, 27]]
const FEES := [[0, 1250, 2950], [950, 1600, 3200], [1450, 1900, 3600]]
const MAX_RANK := 3
var levels := START.duplicate()
var selected := 0


static func valid(ranks: Variant, slot: int) -> bool:
	if not ranks is Array or ranks.size() != TITLES.size() or slot < 0 or slot >= ranks.size():
		return false
	for v in ranks:
		if typeof(v) not in [TYPE_INT, TYPE_FLOAT] or v != floor(v) or v < 0 or v > MAX_RANK:
			return false
	return ranks[0] > 0 and ranks[slot] > 0


static func strength(kind: int, rank: int) -> int:
	return VALUES[kind][maxi(rank - 1, 0)]


static func rate(kind: int) -> float:
	return 60. / INTERVALS[kind]


func equip(slot: int) -> bool:
	if slot < 0 or slot >= levels.size() or levels[slot] <= 0:
		return false
	selected = slot
	return true


func cycle(direction: int = 1) -> void:
	for i in levels.size():
		if equip(posmod(selected + direction * (i + 1), levels.size())):
			return


func damage() -> int:
	return strength(selected, levels[selected])


func reach() -> float:
	return DISTANCES[selected] / 5.
