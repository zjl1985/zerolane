extends RefCounted

const PORTS := ["晨星港", "远岬站"]
const GOODS := [["净水滤芯", "温控组件", "温室设备"], ["钛合金", "陶瓷基板", "稀土矿砂"]]
const LOADS := [6, 16, 30]
const COST := [[42, 54, 62], [51, 60, 70]]
const MARGINS := [[21, 26, 28], [24, 22, 32]]
var port := 0
var credits := 2400
var order := -1
var trips := 0
var escorts := 0
var best := 0
var frame := 0
var purchased := false
var equipment := [true, true, true]
var path := "user://career-v1.json"


func quantity() -> int:
	return 0 if order < 0 else LOADS[order]


func price(i: int) -> int:
	return COST[port][i] * LOADS[i]


func profit(i: int) -> int:
	return (MARGINS[port][i] + (trips * 7 + i * 3) % 9) * LOADS[i]


func load_order(i: int, modules: Array) -> String:
	if order != -1 or i < 0 or i >= LOADS.size():
		return "已有运单"
	if not modules[2] and LOADS[i] > 8:
		return "请先安装外挂货舱"
	if price(i) > credits:
		return "余额不足"
	var previous := equipment
	equipment = modules.duplicate()
	order = i
	credits -= price(i)
	if not save():
		credits += price(i)
		order = -1
		equipment = previous
		return "存档失败，未扣款"
	return ""


func settle(delivered: bool) -> bool:
	if order < 0:
		return false
	var original := order
	var payment := price(order)
	if delivered:
		payment += profit(order)
		port = 1 - port
		trips += 1
	credits += payment
	order = -1
	if save():
		return true
	if delivered:
		port = 1 - port
		trips -= 1
	credits -= payment
	order = original
	return false


func save() -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(
		JSON.stringify(
			{
				"version": 1,
				"drive": drive_level,
				"port": port,
				"credits": credits,
				"order": order,
				"trips": trips,
				"equipment": equipment,
				"escorts": escorts,
				"best": best,
				"frame": frame,
				"purchased": purchased
			}
		)
	)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return (
		ok
		and (
			DirAccess.rename_absolute(
				ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)
			)
			== OK
		)
	)


func restore() -> bool:
	if not FileAccess.file_exists(path):
		return true
	var state = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not state is Dictionary or state.get("version") != 1:
		return false
	for key in ["drive", "escorts", "best", "frame"]:
		if not state.has(key):
			state[key] = 0
	for k in ["port", "credits", "order", "trips", "drive", "escorts", "best", "frame"]:
		if typeof(state.get(k)) not in [TYPE_FLOAT, TYPE_INT] or state[k] != floor(state[k]):
			return false
	if (
		state.port not in [0.0, 1.0]
		or state.order < -1
		or state.order > 2
		or state.trips < 0
		or state.credits < 0
	):
		return false
	if not state.get("equipment") is Array or state.equipment.size() != 3:
		return false
	for item in state.equipment:
		if not item is bool:
			return false
	if state.order > 0 and not state.equipment[2]:
		return false
	if state.drive < 0 or state.drive > UPGRADE_COST.size():
		return false
	if state.escorts < 0 or state.best < 0:
		return false
	if not state.get("purchased", false) is bool or state.frame < 0 or state.frame > 1:
		return false
	if state.frame == 1 and not state.get("purchased", false):
		return false
	purchased = state.get("purchased", false)
	frame = int(state.frame)
	escorts = int(state.escorts)
	best = int(state.best)
	drive_level = int(state.drive)
	port = int(state.port)
	credits = int(state.credits)
	order = int(state.order)
	trips = int(state.trips)
	equipment = state.equipment
	return true


const UPGRADE_COST := [2700, 4200, 6400]
var drive_level := 0


func upgrade(modules: Array) -> String:
	if order >= 0:
		return "请先完成当前运单"
	if drive_level >= UPGRADE_COST.size():
		return "引擎已满级"
	var charge: int = UPGRADE_COST[drive_level]
	if credits - charge < price(0):
		return "余额不足，需保留下一单货款"
	var previous := equipment
	equipment = modules.duplicate()
	credits -= charge
	drive_level += 1
	if save():
		return "引擎升级成功，巡航上限 +20 m/s"
	credits += charge
	drive_level -= 1
	equipment = previous
	return "存档失败，未扣款"


const Escort = preload("res://src/sim/escort.gd")


# Escort and cargo charters are exclusive. Only a successful write consumes the
# flight record, so a failed save can be retried without crediting it twice.
func deliver(convoy: Escort, modules: Array) -> bool:
	var payment := convoy.payout()
	if payment <= 0 or convoy.accepted or order >= 0:
		return false
	var old_best := best
	var old_modules := equipment
	credits += payment
	escorts += 1
	best = maxi(best, payment)
	equipment = modules.duplicate()
	port = 1 - port
	if save():
		convoy.accepted = true
		return true
	credits -= payment
	escorts -= 1
	best = old_best
	equipment = old_modules
	port = 1 - port
	return false


const Fleet = preload("res://src/sim/fleet.gd")


func change_ship(modules: Array) -> String:
	if order >= 0:
		return "请先完成当前运单"
	var charge := 0 if purchased else Fleet.PRICE
	if credits - charge < price(0) and charge > 0:
		return "余额不足，需保留下一单货款"
	var old_equipment := equipment
	var previously_owned := purchased
	equipment = modules.duplicate()
	credits -= charge
	purchased = true
	frame = 1 - frame
	if save():
		return ""
	equipment = old_equipment
	purchased = previously_owned
	credits += charge
	frame = 1 - frame
	return "存档失败，未更换飞船"
