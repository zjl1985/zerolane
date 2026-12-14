extends Node3D

const Ship = preload("res://src/view/ship.gd")
const BRASS = Color("e4b47d")
const MUTED = Color("bdbbb5")
const GOLD = Color("ff9351")
var backdrop := ShaderMaterial.new()
var ship := Ship.new()
var hud := Control.new()
var font := SystemFont.new()
var config := [true,true,true]
var camera := Camera3D.new()
var pitch := .295

var ledger := preload("res://src/sim/ledger.gd").new()
var selected := 0
var notice := ""
var read_only := false
var flight:Node3D
var demo := false
var ticks := 0
var hum := preload("res://src/flight/sound.gd").new()

func _ready() -> void:
	font.font_names = PackedStringArray(["Noto Sans CJK SC","PingFang SC","Microsoft YaHei","sans-serif"])
	var bg := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(40,25)
	bg.mesh = quad
	var m := backdrop
	m.shader = preload("res://src/view/orbit.gdshader")
	m.set_shader_parameter("hangar",preload("res://src/view/hangar.png"))
	bg.material_override = m
	camera.add_child(bg)
	bg.position.z = -50
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.83,.85,.93)
	env.ambient_light_energy = .47
	camera.environment = env
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.16

	add_child(ship)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-37,-74,0)
	sun.light_energy = 1.19
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=32
	sun.shadow_bias=.045
	sun.light_color=Color("fff0df")
	add_child(hud)
	hud.draw.connect(draw_hud)
	add_child(hum)
	hum.pitch_scale=.72
	demo="--demo" in OS.get_cmdline_user_args()
	if not demo and not "--capture" in OS.get_cmdline_user_args():
		read_only=not ledger.restore()
		config=ledger.equipment.duplicate()
		selected=maxi(0,ledger.order)
	if demo:
		config=[false,true,false]
		ship.rotation.y=-.67
	refresh()
	aim()
	if "--capture" in OS.get_cmdline_user_args():
		for mode in ["heavy","light","rear","studio"]:
			if mode=="light":
				config=[false,false,false]
			if mode=="rear":
				config=[true,true,true]
				ship.rotation.y=2.85
				pitch=.19
			if mode=="studio":
				hud.visible=false
				ship.rotation.y=0
				pitch=.31
				camera.size=7.65
			refresh()
			aim()
			await RenderingServer.frame_post_draw
			var result := get_viewport().get_texture().get_image().save_png(OS.get_environment("ZEROLANE_CAPTURE_DIR").path_join(mode)+".png")
			assert(result==OK)
		get_tree().quit()

func aim() -> void:
	camera.h_offset = camera.size*.283 if hud.visible else 0.0
	camera.position = Vector3(.757*cos(pitch),sin(pitch),.653*cos(pitch))*19
	camera.look_at(Vector3.ZERO)

func refresh() -> void:
	backdrop.set_shader_parameter("outpost",ledger.port==1)
	ship.build(config[0],config[1],config[2])
	hud.queue_redraw()

func launch() -> void:
	ship.hide()
	hud.hide()
	hum.stop()
	flight=preload("res://src/flight/flight.gd").new()
	add_child(flight)
	flight.start(config,font,demo,ledger.port if ledger.order>=0 else -1,ledger.drive_level)
	if ledger.order>=0:
		flight.manifest="%s   %d t    /    +%d CR"%[ledger.GOODS[ledger.port][ledger.order],ledger.quantity(),ledger.profit(ledger.order)]

func toggle(i:int) -> void:
	if i==2 and ledger.quantity()>8:
		notice="货物超过 8 t，不能拆除货舱"
		hud.queue_redraw()
		return
	notice=""
	config[i]=not config[i]
	refresh()

func _physics_process(dt:float) -> void:
	if not demo: return
	ticks+=1
	if ticks<240:
		ship.rotation.y+=dt*.295
		pitch=.28+.09*sin(ticks*PI/240)
	if ticks==63: toggle(0)
	if ticks==132: toggle(2)
	if ticks==240: launch()
	if ticks==1080:
		get_tree().quit()

func return_to_port() -> void:
	remove_child(flight)
	flight.queue_free()
	flight=null
	camera.make_current()
	backdrop.set_shader_parameter("outpost",ledger.port==1)
	ship.show()
	hud.show()
	if hum.stream: hum.play()
	aim()
	hud.queue_redraw()

func order_action() -> void:
	if read_only: return
	if ledger.order<0:
		notice=ledger.load_order(selected,config)
		if notice=="": notice="装货完成，按 Enter 离港"
	else:
		notice="已卸货并退回货款" if ledger.settle(false) else "退款失败，请检查存档"
	hud.queue_redraw()

func _input(event:InputEvent) -> void:
	if demo: return
	var key:int=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
	if flight:
		if key==KEY_F and ledger.order>=0 and flight.pilot.can_dock():
			var gain := ledger.profit(ledger.order)
			ledger.equipment=config.duplicate()
			if ledger.settle(true):
				notice="已交货   ·   净赚 %d CR   ·   已存档"%gain
				selected=0
				return_to_port()
			else:
				flight.save_error=true
		elif key==KEY_ESCAPE or key==KEY_R:
			return_to_port()
			if key==KEY_R: launch()
		return
	if hud.visible:
		var click := Vector2(-1,-1)
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			click=event.position
		if key==KEY_U or Rect2(47,242,338,64).has_point(click):
			if not read_only:
				notice=ledger.upgrade(config)
				hud.queue_redraw()
			return
		if key==KEY_T or Rect2(668,677,285,59).has_point(click):
			order_action()
			return
		if key==KEY_TAB or Rect2(53,670,568,72).has_point(click):
			if ledger.order<0:
				selected=(selected+1)%3
				notice=""
				hud.queue_redraw()
			return
		if Rect2(668,743,285,45).has_point(click):
			launch()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ENTER:
		launch()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE:
		hud.visible=not hud.visible
		aim()
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		ship.rotation.y += event.relative.x*.009
		pitch=clampf(pitch+event.relative.y*.006,.13,.84)
		aim()
	if event is InputEventMouseButton and event.pressed:
		if hud.visible and event.button_index==MOUSE_BUTTON_LEFT:
			for i in 3:
				if Rect2(1040,207+i*95,338,80).has_point(event.position):
					toggle(i)
			if Rect2(1040,673,338,57).has_point(event.position):
				config=[true,true,true]
				ship.rotation.y=0
				pitch= .295
				camera.size=10.16
				aim()
				refresh()
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			camera.size=clampf(camera.size+(-.5 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .5),7,13)
			aim()

func label(x:float,y:float,s:String,sz:int=16,c:Color=Color.WHITE) -> void:
	hud.draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func rect(x:float,y:float,w:float,h:float,c:Color) -> void:
	hud.draw_rect(Rect2(x,y,w,h),c)

func draw_hud() -> void:
	for i in 3:
		var x := 46+i*11
		hud.draw_line(Vector2(x,55),Vector2(x+14,31),BRASS,6,true)
	label(100,52,"Z E R O L A N E",20)
	label(306,51,"/     零号航线     /     轨道船坞",16,MUTED)
	label(1085,51,"%s     /     %d CR     ·     %d 趟"%[ledger.PORTS[ledger.port],ledger.credits,ledger.trips],16,BRASS)
	rect(44,81,1352,1,Color("81756a"))
	label(48,128,"ZL–01    /    MODULAR COURIER",15,BRASS)
	label(44,189,"雨燕号",48)
	label(48,223,"轻型运输舰    ·    固定核心船体",16)
	if demo:
		label(50,713,"ENTER    /    离港试飞",20,BRASS)
	else:
		draw_orders()
		rect(47,242,318,57,Color("0e161eec"))
		var level := ledger.drive_level
		var upgrade_text := "U   升级   %d CR"%ledger.UPGRADE_COST[level] if level<3 else "已满级"
		label(62,278,"动力  Lv.%d     /     %s"%[level,upgrade_text],16,BRASS)
	rect(1016,114,382,646,Color("101319e6"))
	rect(1016,114,65,3,BRASS)
	label(1041,171,"模块装配",26)
	label(1270,168,"点击切换",15,MUTED)
	for i in 3:
		var y := 207+i*95
		rect(1040,y,334,80,Color("25282bdf"))
		rect(1040,y,3,80,BRASS if config[i] else MUTED)
		label(1062,y+28,["机翼   /   WING","引擎   /   DRIVE","货舱   /   CARGO"][i],13,MUTED)
		label(1062,y+61,["远航后掠翼","双联增压引擎","外挂货舱 × 6"][i] if config[i] else ["短翼","标准引擎","内置货舱"][i],20)
		label(1310,y+50,"‹    ›",23,BRASS)
	label(1040,535,"预计性能",16,GOLD)
	var stats := [8+24*int(config[2]),220+20*ledger.drive_level+90*int(config[1])-70*int(config[2]),68+22*int(config[0])-26*int(config[2])]
	for i in 3:
		var y := 571+i*35
		label(1040,y,["载货量","巡航速度","机动性"][i],15,MUTED)
		rect(1128,y-9,143,5,Color("474544"))
		rect(1128,y-9,143.0*stats[i]/[40,370,100][i],5,BRASS)
		label(1290,y,str(stats[i])+[" t"," m/s"," %"][i],15)
	rect(1040,673,334,57,BRASS)
	label(1152,708,"恢复初始配置",18,Color("091721"))

func draw_orders() -> void:
	var active := ledger.order>=0
	var i := ledger.order if active else selected
	var source := ledger.port
	rect(36,627,936,164,Color("090f15f4"))
	rect(36,627,4,164,BRASS)
	label(60,660,"运单    /    %s    →    %s"%[ledger.PORTS[source],ledger.PORTS[1-source]],18,BRASS)
	label(60,703,"%s   %d t     ·     货款 %d    /    净赚 %d CR"%[ledger.GOODS[source][i],ledger.LOADS[i],ledger.price(i),ledger.profit(i)],20)
	label(60,737,"已装船   ·   进港后按 F 交货" if active else "Tab 切换运单      ·      空舱起飞可自由试飞",16,MUTED)
	label(60,771,notice if notice else "拖动旋转    /    滚轮缩放    /    空格隐藏界面",16,BRASS if notice else MUTED)
	rect(668,677,285,59,BRASS)
	label(720,713,"T    取消并退款" if active else "T    接单并装货",19,Color("111820"))
	label(709,773,"Enter    运货出港" if active else "Enter    自由试飞",18)
	if read_only: label(674,658,"存档异常，交易已锁定",16,GOLD)
