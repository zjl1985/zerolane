extends RefCounted

const Arsenal = preload("res://src/sim/arsenal.gd")
const Sector = preload("res://src/sim/sector.gd")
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
var ranks := Arsenal.START.duplicate()
var weapon := 0
var patrols := 0
var takedowns := 0
var best_sector := 0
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
				"purchased": purchased,
				"weapon": weapon,
				"ranks": ranks,
				"patrols": patrols,
				"takedowns": takedowns,
				"best_sector": best_sector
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
	for key in ["drive", "escorts", "best", "frame", "weapon", "patrols", "takedowns", "best_sector"]:
		if not state.has(key):
			state[key] = 0
	for k in [
		"port",
		"credits",
		"order",
		"trips",
		"drive",
		"escorts",
		"best",
		"frame",
		"weapon",
		"patrols",
		"takedowns",
		"best_sector"
	]:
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
	var levels = state.get("ranks", Arsenal.START)
	if (
		not Arsenal.valid(levels, int(state.weapon))
		or minf(state.patrols, minf(state.takedowns, state.best_sector)) < 0
	):
		return false
	ranks = levels.duplicate()
	for i in ranks.size():
		ranks[i] = int(ranks[i])
	weapon = int(state.weapon)
	patrols = int(state.patrols)
	takedowns = int(state.takedowns)
	best_sector = int(state.best_sector)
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
	if convoy is Sector or payment <= 0 or convoy.accepted or order >= 0:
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


# Buying also equips the newly unlocked slot. Upgrading another slot leaves
# the current selection untouched. A failed write never changes the loadout.
func fit(slot: int, upgrade_rank: bool, modules: Array) -> String:
	if order >= 0:
		return "请先完成当前运单"
	if slot < 0 or slot >= ranks.size():
		return "武器不存在"
	var rank: int = ranks[slot]
	if upgrade_rank and rank == 0:
		return "请先解锁武器"
	if upgrade_rank and rank >= Arsenal.MAX_RANK:
		return "已达到最高等级"
	var advance := upgrade_rank or rank == 0
	var cost: int = Arsenal.FEES[slot][rank] if advance else 0
	if cost > 0 and credits - cost < price(0):
		return "余额不足，需保留 %d CR 作为下一单货款" % price(0)
	var old_modules := equipment
	var previous := weapon
	equipment = modules.duplicate()
	credits -= cost
	if advance:
		ranks[slot] += 1
	if not upgrade_rank:
		weapon = slot
	if save():
		return ""
	credits += cost
	weapon = previous
	ranks[slot] = rank
	equipment = old_modules
	return "存档失败，未更改武器"


func manifest(run: Sector) -> void:
	if order < 0:
		return
	run.order = order
	run.cargo_name = "%s    %d t" % [GOODS[port][order], quantity()]
	run.deposit = price(order)
	run.margin = profit(order)
	run.location = (1 - port) as Sector.NodeId
	run.show_message("送往%s    /    可自由改道，抵达后靠泊交货" % PORTS[1 - port], 4.)


# Freight is prepaid. Present net profit to the player, but return the original
# deposit too. The port, manifest, bounty and loot are a single save transaction.
func dock_sector(run: Sector, modules: Array) -> bool:
	if (
		run.phase != Escort.Phase.CLEARED
		or run.accepted
		or run.order != order
		or run.start_port != port
		or run.landed not in [0, 1]
	):
		return false
	if (
		order >= 0
		and (
			run.deposit != price(order) or run.margin != profit(order) or (quantity() > 8 and not modules[2])
		)
	):
		return false
	var value := run.payout()
	var payment := value + (run.deposit if run.delivered() else 0)
	var previous := equipment
	var record := best_sector
	equipment = modules.duplicate()
	credits += payment
	patrols += 1
	takedowns += run.kills
	best_sector = maxi(best_sector, value)
	port = run.landed
	if run.delivered():
		order = -1
		trips += 1
	if save():
		run.accepted = true
		return true
	if run.delivered():
		order = run.order
		trips -= 1
	port = run.start_port
	best_sector = record
	takedowns -= run.kills
	patrols -= 1
	credits -= payment
	equipment = previous
	return false
