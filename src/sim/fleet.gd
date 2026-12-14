extends RefCounted

const TITLES := ["雨燕号", "夜隼号"]
const CALLSIGNS := ["雨燕", "夜隼"]
const SERIALS := ["ZL–01", "ZL–09"]
const MODELS := ["SWIFT", "KESTREL"]
const CLASSES := ["轻型运输舰", "高速护航舰"]
const PRICE := 3000


static func stats(frame: int, modules: Array, level: int) -> Array[int]:
	var loadout := 8 + 24 * int(modules[2])
	var cruise := 220 + 20 * level + 90 * int(modules[1]) - 70 * int(modules[2]) + 28 * frame
	var maneuver := 68 + 22 * int(modules[0]) - 26 * int(modules[2]) + 9 * frame
	return [loadout, cruise, maneuver]


static func parts(frame: int, modules: Array) -> Array[String]:
	var wings := ["远航后掠翼", "巡弋前掠翼"]
	var drive := "双联增压引擎" if modules[1] else "标准巡航引擎"
	var cargo := "外挂货舱  ×  6" if modules[2] else "内置货舱"
	return [wings[frame] if modules[0] else "轻量短翼", drive, cargo]
