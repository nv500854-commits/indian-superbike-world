extends Node3D

enum State { MENU, GARAGE, SETUP, PLAY, PAUSE, OVER }

const LANES := [-4.6, -1.55, 1.55, 4.6]
const MODES := ["Highway Rush", "Race (3 km)", "Free Ride"]
const RACE_LENGTH := 3000.0
const SAVE := "user://save.cfg"

var state := State.MENU
var world: World
var camera: Camera3D
var bike: Node3D
var ui: CanvasLayer
var screen_root: Control

# saved settings
var bike_id := 0
var paint := 0
var exhaust := 0
var map_id := 0
var mode := 0
var manual := false
var tilt := false
var music_on := true
var high_graphics := false # low is safer on phones
var best := {}

# ride values
var speed := 0.0
var distance := 0.0
var score := 0.0
var gear := 1
var nitro := 1.0
var lives := 3
var safe_time := 0.0
var countdown := 0.0
var first_person := false
var near_count := 0
var traffic: Array = []
var rivals: Array = []
var buttons := {}
var hud := {}
var flames: Array[Node3D] = []
var sounds := {}
var lamp: OmniLight3D

func _ready() -> void:
	_load()
	world = World.new()
	add_child(world)
	camera = Camera3D.new()
	camera.far = 600.0
	add_child(camera)
	lamp = OmniLight3D.new() # lights up the bike in menus and at night
	lamp.omni_range = 9.0
	add_child(lamp)
	ui = CanvasLayer.new()
	add_child(ui)
	for n in ["engine", "crash", "coin", "horn", "music"]:
		var p := AudioStreamPlayer.new()
		add_child(p)
		sounds[n] = p
	sounds.crash.stream = Sfx.crash()
	sounds.coin.stream = Sfx.tone(880, 0.18, 0.3)
	sounds.horn.stream = Sfx.tone(392, 0.5, 0.45)
	sounds.music.stream = Sfx.music()
	sounds.music.volume_db = -12
	if music_on:
		sounds.music.play()
	world.high = high_graphics
	_apply_graphics()
	world.setup(map_id)
	_show_menu()

# ---------------- saving ----------------
func _load() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE) != OK:
		return
	for k in ["bike_id", "paint", "exhaust", "map_id", "mode", "manual", "tilt", "music_on", "high_graphics", "best"]:
		set(k, f.get_value("game", k, get(k)))

func _save() -> void:
	var f := ConfigFile.new()
	for k in ["bike_id", "paint", "exhaust", "map_id", "mode", "manual", "tilt", "music_on", "high_graphics", "best"]:
		f.set_value("game", k, get(k))
	f.save(SAVE)

# ---------------- menu screens ----------------
func _clear_ui() -> void:
	for c in ui.get_children():
		ui.remove_child(c)
		c.queue_free()
	buttons.clear()
	hud.clear()
	screen_root = Control.new()
	screen_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(screen_root)

func _style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(16)
	s.set_content_margin_all(12)
	return s

func _button(text: String, action: Callable, parent: Control, width := 360, color := Color(0.05, 0.07, 0.12, 0.82)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 68)
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_stylebox_override("normal", _style(color))
	b.add_theme_stylebox_override("hover", _style(color))
	b.add_theme_stylebox_override("pressed", _style(Color("e8590c")))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _label(text: String, size: int, parent: Control, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

func _column(preset: Control.LayoutPreset) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	screen_root.add_child(v)
	v.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 36)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH if preset in [Control.PRESET_CENTER, Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM] else (Control.GROW_DIRECTION_BEGIN if preset == Control.PRESET_CENTER_RIGHT else Control.GROW_DIRECTION_END)
	v.grow_vertical = Control.GROW_DIRECTION_BOTH if preset in [Control.PRESET_CENTER, Control.PRESET_CENTER_LEFT, Control.PRESET_CENTER_RIGHT] else (Control.GROW_DIRECTION_BEGIN if preset == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_END)
	return v

func _show_bike() -> void:
	if bike:
		bike.queue_free()
	bike = Bikes.make(bike_id, paint, exhaust, state != State.GARAGE)
	add_child(bike)
	flames.clear()
	for tip in bike.get_meta("tips"):
		var f := Node3D.new()
		f.position = tip + Vector3(0, 0, 0.2)
		bike.add_child(f)
		Build.cyl(f, 0.07, 0.0, 0.5, Vector3(0, 0, 0.1), Build.mat(Color("4fc3ff"), 0, 1, 3.0), Vector3(90, 0, 0), 8)
		f.visible = false
		flames.append(f)

func _show_menu() -> void:
	state = State.MENU
	sounds.engine.stop()
	_clear_traffic()
	_show_bike()
	_clear_ui()
	var v := _column(Control.PRESET_CENTER_LEFT)
	_label("INDIAN SUPERBIKE\nWORLD 3D", 46, v, Color("ffb300"))
	_button("RIDE", _show_setup, v, 460, Color("e8590c"))
	_button("GARAGE", _show_garage, v, 460)
	_button("Gears: " + ("Manual" if manual else "Automatic"), func(): manual = not manual; _save(); _show_menu(), v, 460)
	_button("Steering: " + ("Tilt phone" if tilt else "Buttons"), func(): tilt = not tilt; _save(); _show_menu(), v, 460)
	_button("Graphics: " + ("High" if high_graphics else "Low"), _toggle_graphics, v, 460)
	_button("Music: " + ("On" if music_on else "Off"), _toggle_music, v, 460)

func _apply_graphics() -> void:
	get_viewport().scaling_3d_scale = 1.0 if high_graphics else 0.7
	Engine.max_fps = 60 if high_graphics else 45

func _toggle_graphics() -> void:
	high_graphics = not high_graphics
	_apply_graphics()
	world.high = high_graphics
	world.setup(map_id)
	_save()
	_show_menu()

func _toggle_music() -> void:
	music_on = not music_on
	if music_on:
		sounds.music.play()
	else:
		sounds.music.stop()
	_save()
	_show_menu()

func _show_garage() -> void:
	state = State.GARAGE
	_show_bike()
	_clear_ui()
	var d: Dictionary = Bikes.LIST[bike_id]
	var top := _column(Control.PRESET_CENTER_TOP)
	_label(d.name, 48, top)
	_label("Top speed %d km/h    Power %d/10    Handling %d/10" % [d.top, roundi(d.acc / 2.6), roundi(d.grip - 0.5)], 26, top, Color("ffd54f"))
	var left := _column(Control.PRESET_CENTER_LEFT)
	_button("<  Bike", _cycle.bind("bike_id", -1, Bikes.LIST.size()), left, 220)
	var right := _column(Control.PRESET_CENTER_RIGHT)
	_button("Bike  >", _cycle.bind("bike_id", 1, Bikes.LIST.size()), right, 220)
	var bottom := _column(Control.PRESET_CENTER_BOTTOM)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	bottom.add_child(row)
	_button("Colour: " + ["Factory", "Red", "Blue", "Green", "Orange", "Yellow", "White", "Black", "Purple"][paint], _cycle.bind("paint", 1, Bikes.PAINTS.size()), row, 260)
	_button("Exhaust: " + Bikes.EXHAUSTS[exhaust], _cycle.bind("exhaust", 1, Bikes.EXHAUSTS.size()), row, 340)
	_button("Hear it", _rev, row, 180)
	_button("DONE", _show_menu, row, 180, Color("e8590c"))

func _cycle(key: String, step: int, count: int) -> void:
	set(key, posmod(get(key) + step, count))
	_save()
	_show_garage()
	if key == "exhaust":
		_rev()

func _rev() -> void:
	sounds.engine.stream = Sfx.engine(exhaust)
	sounds.engine.pitch_scale = 0.8
	sounds.engine.volume_db = -4
	sounds.engine.play()
	var t := create_tween()
	t.tween_property(sounds.engine, "pitch_scale", 2.4, 0.5)
	t.tween_property(sounds.engine, "pitch_scale", 0.8, 0.7)
	t.tween_callback(func(): if state == State.GARAGE: sounds.engine.stop())

func _show_setup() -> void:
	state = State.SETUP
	_clear_ui()
	var v := _column(Control.PRESET_CENTER)
	_label("CHOOSE MAP AND MODE", 40, v, Color("ffb300"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	for i in World.MAPS.size():
		_button(World.MAPS[i].name, _pick_map.bind(i), grid, 300, Color("2e7d32") if i == map_id else Color(0.05, 0.07, 0.12, 0.82))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	for i in MODES.size():
		_button(MODES[i], func(): mode = i; _save(); _show_setup(), row, 300, Color("1565c0") if i == mode else Color(0.05, 0.07, 0.12, 0.82))
	_label("Best: %d" % best.get("%d_%d" % [map_id, mode], 0), 28, v)
	_button("START", _start_ride, v, 300, Color("e8590c"))
	_button("Back", _show_menu, v, 300)

func _pick_map(i: int) -> void:
	map_id = i
	world.setup(i)
	_save()
	_show_setup()

# ---------------- riding ----------------
func _start_ride() -> void:
	state = State.PLAY
	_clear_traffic()
	_show_bike()
	speed = 0.0
	distance = 0.0
	score = 0.0
	gear = 1
	nitro = 1.0
	lives = 3
	safe_time = 0.0
	near_count = 0
	countdown = 3.0
	bike.position = Vector3(1.55, 0, 0)
	camera.position = Vector3(1.55, 2.4, 4.2)
	_build_hud()
	sounds.engine.stream = Sfx.engine(exhaust)
	sounds.engine.volume_db = -6
	sounds.engine.play()
	if mode == 0:
		for i in 9:
			_add_traffic(-55.0 - i * 38.0)
	elif mode == 1:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var top: float = Bikes.LIST[bike_id].top / 3.6
		for i in 5:
			var id := (bike_id + 1 + i * 2) % Bikes.LIST.size()
			var node := Bikes.make(id, 0, i % Bikes.EXHAUSTS.size())
			add_child(node)
			var lane: float = LANES[i % 4]
			node.position = Vector3(lane, 0, -3.0 - i * 3.5)
			rivals.append({"node": node, "dist": 3.0 + i * 3.5, "speed": 0.0, "lane": lane, "top": top * (0.80 + i * 0.045), "name": Bikes.LIST[id].name})

func _clear_traffic() -> void:
	for t in traffic + rivals:
		t.node.queue_free()
	traffic.clear()
	rivals.clear()

func _vehicle(kind: int) -> Node3D:
	var n := Node3D.new()
	var paints := ["c62828", "1565c0", "eeeeee", "37474f", "f9a825", "6a1b9a"]
	var body := Build.mat(Color(paints[randi() % paints.size()]), 0.5, 0.25)
	var glass := Build.mat(Color("18242f"), 0.8, 0.08)
	var black := Build.mat(Color("111111"))
	var wx := 0.85
	var wz := 1.35
	var wr := 0.34
	match kind:
		0: # car
			Build.box(n, Vector3(1.8, 0.6, 4.0), Vector3(0, 0.65, 0), body)
			Build.box(n, Vector3(1.6, 0.55, 2.0), Vector3(0, 1.2, 0.2), glass)
			Build.box(n, Vector3(1.64, 0.08, 1.6), Vector3(0, 1.5, 0.3), body)
		1: # auto rickshaw
			Build.box(n, Vector3(1.4, 0.7, 2.2), Vector3(0, 0.75, 0), Build.mat(Color("1b7a3a"), 0.3, 0.4))
			Build.box(n, Vector3(1.3, 0.8, 1.5), Vector3(0, 1.45, 0.2), black)
			Build.box(n, Vector3(1.44, 0.18, 1.8), Vector3(0, 1.94, 0.1), Build.mat(Color("f2c200"), 0.2, 0.4))
			wx = 0.65
			wz = 0.75
			wr = 0.27
		2: # truck
			Build.box(n, Vector3(2.2, 1.8, 1.8), Vector3(0, 1.45, -2.1), body)
			Build.box(n, Vector3(2.0, 0.7, 0.05), Vector3(0, 1.85, -3.02), glass)
			Build.box(n, Vector3(2.3, 2.3, 4.2), Vector3(0, 1.75, 1.1), Build.mat(Color("d9722b"), 0.1, 0.8))
			Build.box(n, Vector3(2.34, 0.25, 4.24), Vector3(0, 2.2, 1.1), Build.mat(Color("2e7d32")))
			wx = 1.05
			wz = 2.2
			wr = 0.5
		3: # bus
			Build.box(n, Vector3(2.3, 2.2, 7.0), Vector3(0, 1.6, 0), body)
			Build.box(n, Vector3(2.34, 0.7, 6.4), Vector3(0, 2.0, 0), glass)
			wx = 1.05
			wz = 2.4
			wr = 0.5
	for x in [-wx, wx]:
		for z in [-wz, wz]:
			Build.cyl(n, wr, wr, 0.28, Vector3(x, wr, z), black, Vector3(0, 0, 90))
	var back: float = [2.0, 1.12, 3.22, 3.52][kind]
	for x in [-0.55, 0.55]:
		Build.box(n, Vector3(0.3, 0.14, 0.05), Vector3(x, 0.8, back), Build.mat(Color("ff1a1a"), 0, 0.4, 2.0))
	Build.merge(n)
	n.set_meta("length", [4.0, 2.3, 6.3, 7.0][kind])
	n.set_meta("width", [1.8, 1.4, 2.3, 2.3][kind])
	return n

func _add_traffic(z: float) -> void:
	var node := _vehicle(randi() % 4)
	add_child(node)
	var t := {"node": node, "speed": 0.0, "passed": false}
	traffic.append(t)
	_place_traffic(t, z)

func _place_traffic(t: Dictionary, z: float) -> void:
	# never fill all lanes at the same spot
	var lane: float = LANES[randi() % 4]
	for tries in 6:
		var clear := true
		for o in traffic:
			if o != t and abs(o.node.position.z - z) < 16.0:
				clear = false
		if clear:
			break
		z -= 17.0
	t.node.position = Vector3(lane, 0, z)
	t.speed = randf_range(13.0, 24.0)
	t.passed = false

func _touch(key: String, text: String, size: Vector2, color: Color) -> void:
	var r := int(min(size.x, size.y) / 4)
	var img := Image.create(int(size.x), int(size.y), false, Image.FORMAT_RGBA8)
	for y in int(size.y):
		for x in int(size.x):
			var dx: float = max(max(r - x, x - (size.x - 1 - r)), 0)
			var dy: float = max(max(r - y, y - (size.y - 1 - r)), 0)
			var d := sqrt(dx * dx + dy * dy)
			if d <= r:
				var edge: bool = d > r - 4 or x < 4 or y < 4 or x > size.x - 5 or y > size.y - 5
				img.set_pixel(x, y, Color(1, 1, 1, 0.7) if edge else color)
	var b := TouchScreenButton.new()
	b.texture_normal = ImageTexture.create_from_image(img)
	var l := _label(text, 32, screen_root)
	screen_root.remove_child(l)
	l.size = size
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	screen_root.add_child(b)
	buttons[key] = b

func _build_hud() -> void:
	_clear_ui()
	var dark := Color(0, 0, 0, 0.38)
	_touch("left", "<", Vector2(180, 180), dark)
	_touch("right", ">", Vector2(180, 180), dark)
	_touch("brake", "BRAKE", Vector2(170, 170), Color(0.8, 0.1, 0.1, 0.45))
	_touch("gas", "GAS", Vector2(180, 250), Color(0.1, 0.65, 0.2, 0.45))
	_touch("nitro", "NITRO", Vector2(170, 120), Color(0.1, 0.45, 0.9, 0.5))
	_touch("horn", "HORN", Vector2(130, 90), dark)
	if manual:
		_touch("up", "GEAR +", Vector2(150, 90), dark)
		_touch("down", "GEAR -", Vector2(150, 90), dark)
		buttons.up.pressed.connect(func(): gear = min(gear + 1, 6))
		buttons.down.pressed.connect(func(): gear = max(gear - 1, 1))
	buttons.horn.pressed.connect(func(): sounds.horn.play())
	hud.info = _label("", 30, screen_root)
	hud.info.position = Vector2(28, 18)
	hud.info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud.speed = _label("0", 84, screen_root)
	hud.gear = _label("", 30, screen_root, Color("ffd54f"))
	hud.center = _label("", 90, screen_root, Color("ffb300"))
	hud.cam = _button("Camera", func(): first_person = not first_person, screen_root, 170)
	hud.pause = _button("II", _pause, screen_root, 90)
	_layout()

func _layout() -> void:
	if not buttons.has("gas"):
		return
	var s := get_viewport().get_visible_rect().size
	buttons.left.position = Vector2(30, s.y - 215)
	buttons.right.position = Vector2(240, s.y - 215)
	buttons.gas.position = Vector2(s.x - 210, s.y - 285)
	buttons.brake.position = Vector2(s.x - 400, s.y - 205)
	buttons.nitro.position = Vector2(s.x - 400, s.y - 345)
	buttons.horn.position = Vector2(30, s.y - 325)
	if manual:
		buttons.up.position = Vector2(s.x - 180, s.y - 390)
		buttons.down.position = Vector2(s.x - 180, s.y - 495)
	hud.speed.position = Vector2(s.x / 2 - 150, s.y - 160)
	hud.speed.size.x = 300
	hud.gear.position = Vector2(s.x / 2 - 150, s.y - 55)
	hud.gear.size.x = 300
	hud.center.position = Vector2(0, s.y * 0.2)
	hud.center.size.x = s.x
	hud.pause.position = Vector2(s.x - 120, 20)
	hud.cam.position = Vector2(s.x - 305, 20)

func _pause() -> void:
	if state != State.PLAY:
		return
	state = State.PAUSE
	sounds.engine.stream_paused = true
	_clear_ui()
	var v := _column(Control.PRESET_CENTER)
	_label("PAUSED", 60, v)
	_button("Resume", func(): state = State.PLAY; sounds.engine.stream_paused = false; _build_hud(), v)
	_button("Restart", _start_ride, v)
	_button("Main menu", _show_menu, v)

func _finish(title: String) -> void:
	state = State.OVER
	sounds.engine.stop()
	var key := "%d_%d" % [map_id, mode]
	var record: bool = int(score) > best.get(key, 0)
	if record:
		best[key] = int(score)
		_save()
	_clear_ui()
	var v := _column(Control.PRESET_CENTER)
	_label(title, 70, v, Color("ffb300"))
	_label("Score %d%s\nDistance %.2f km    Near misses %d" % [score, "   NEW BEST!" if record else "", distance / 1000.0, near_count], 34, v)
	_button("Ride again", _start_ride, v, 360, Color("e8590c"))
	_button("Main menu", _show_menu, v)

func _down(key: String, keycode: int) -> bool:
	return (buttons.has(key) and buttons[key].is_pressed()) or Input.is_physical_key_pressed(keycode)

func _process(delta: float) -> void:
	delta = min(delta, 0.05)
	lamp.position = bike.position + Vector3(1.0, 2.8, 2.0)
	lamp.light_energy = 2.0 if state < State.PLAY else (1.6 if World.MAPS[map_id].night else 0.0)
	var t := Time.get_ticks_msec() / 1000.0
	match state:
		State.MENU, State.GARAGE, State.SETUP:
			bike.position = Vector3(1.55, 0, 0)
			bike.rotation = Vector3(0, fposmod(t * 0.4, TAU), 0)
			var offset := Vector3(-1.2, 1.5, 3.4) if state == State.MENU else Vector3(0, 1.35, 3.0)
			camera.position = bike.position + offset
			camera.look_at(bike.position + (Vector3(-1.2, 0.7, 0) if state == State.MENU else Vector3(0, 0.55, 0)))
			camera.fov = 60
		State.PLAY:
			_ride(delta)

func _ride(delta: float) -> void:
	var d: Dictionary = Bikes.LIST[bike_id]
	var top: float = d.top / 3.6
	var waiting := countdown > 0.0
	if waiting:
		countdown -= delta
		hud.center.text = str(ceili(countdown)) if countdown > 0 else "GO!"
		if countdown <= 0.0:
			sounds.coin.play()
	safe_time -= delta
	if not waiting and safe_time < 0.0 and countdown > -1.0:
		countdown -= delta
	if countdown <= -0.9 and hud.center.text == "GO!":
		hud.center.text = ""

	var gas := _down("gas", KEY_UP) and not waiting
	var braking := _down("brake", KEY_DOWN)
	var boosting := _down("nitro", KEY_SPACE) and nitro > 0.02 and not waiting

	# gears
	var share := speed / top
	if not manual:
		gear = clampi(int(share * 6.0) + 1, 1, 6)
	var gear_top := top * gear / 6.0
	var rpm: float = clamp((speed - top * (gear - 1) / 6.0 * 0.7) / (gear_top - top * (gear - 1) / 6.0 * 0.7), 0.0, 1.1)

	var limit := top * (1.15 if boosting else 1.0)
	if manual:
		limit = min(limit, gear_top * (1.15 if boosting else 1.0))
	var pull: float = d.acc * (1.0 - 0.55 * clamp(share, 0.0, 1.0))
	if manual and speed < top * (gear - 2) / 6.0:
		pull *= 0.3 # gear too high
	if boosting:
		pull += 18.0
		nitro -= delta * 0.35
	else:
		nitro = min(nitro + delta * 0.05, 1.0)
	if braking:
		speed -= 38.0 * delta
	elif (gas or boosting) and speed < limit:
		speed += pull * delta
	else:
		speed -= (22.0 if speed > limit else 6.0) * delta
	speed = clamp(speed, 0.0, top * 1.15)

	# steering
	var steer := 0.0
	if _down("left", KEY_LEFT):
		steer -= 1.0
	if _down("right", KEY_RIGHT):
		steer += 1.0
	if tilt and steer == 0.0:
		steer = clamp(Input.get_accelerometer().x / 3.5, -1.0, 1.0)
	var grip: float = clamp(speed / 14.0, 0.0, 1.0)
	bike.position.x = clamp(bike.position.x + steer * d.grip * grip * delta, -6.3, 6.3)
	bike.rotation = Vector3(0, lerp(bike.rotation.y, -steer * 0.08 * grip, 8.0 * delta), lerp(bike.rotation.z, -steer * 0.5 * grip, 7.0 * delta))
	for w in bike.get_meta("wheels"):
		w.rotate_x(-speed * delta / 0.34)
	for f in flames:
		f.visible = boosting
		f.scale = Vector3.ONE * randf_range(0.8, 1.4)

	var moved := speed * delta
	distance += moved
	world.scroll(moved)
	score += moved * (0.15 if mode == 2 else 0.3 + speed / 100.0)

	# traffic
	for car in traffic:
		var n: Node3D = car.node
		n.position.z += (speed - car.speed) * delta
		var length: float = n.get_meta("length")
		var gap: float = abs(n.position.x - bike.position.x)
		var half: float = n.get_meta("width") / 2.0 + 0.3
		if safe_time <= 0.0 and gap < half and abs(n.position.z) < length / 2.0 + 0.9:
			_crash(car)
		elif not car.passed and n.position.z > 1.0:
			car.passed = true
			if gap < half + 1.1 and speed > 27.0:
				near_count += 1
				score += 100
				nitro = min(nitro + 0.2, 1.0)
				sounds.coin.play()
		if n.position.z > 25.0:
			_place_traffic(car, -370.0 - randf() * 30.0)
		elif n.position.z < -460.0:
			car.speed = min(car.speed, speed)

	# rivals
	var place := 1
	for r in rivals:
		if not waiting:
			r.speed = move_toward(r.speed, r.top + sin(distance * 0.01 + r.lane) * 4.0, d.acc * 0.6 * delta)
			r.dist += r.speed * delta
		var n: Node3D = r.node
		n.position.z = -(r.dist - distance)
		# move aside instead of riding through the player
		var want: float = r.lane
		if abs(n.position.z) < 8.0 and abs(bike.position.x - r.lane) < 1.2:
			want = bike.position.x + (-1.7 if r.lane < bike.position.x else 1.7)
		n.position.x = move_toward(n.position.x, clamp(want, -6.0, 6.0), 3.0 * delta)
		n.visible = n.position.z < 8.0 and n.position.z > -380.0
		if r.dist > distance:
			place += 1

	# camera
	var target := Vector3(bike.position.x, 2.25, 3.9)
	if first_person:
		camera.position = bike.position + Vector3(0, 1.45, -0.35)
		camera.rotation = Vector3(-0.08, 0, bike.rotation.z * 0.35)
	else:
		camera.position = camera.position.lerp(target, min(10.0 * delta, 1.0))
		camera.look_at(Vector3(camera.position.x, 1.0, -4.0))
	bike.visible = safe_time <= 0.0 or int(safe_time * 10) % 2 == 0
	camera.fov = lerp(camera.fov, 62.0 + share * 18.0 + (8.0 if boosting else 0.0), 4.0 * delta)

	sounds.engine.pitch_scale = 0.7 + rpm * 1.6 + gear * 0.08 + (0.3 if boosting else 0.0)

	var info := "%s\nScore %d\n" % [World.MAPS[map_id].name, score]
	if mode == 0:
		info += "Lives %d\n" % max(lives, 0)
	if mode == 1:
		info += "Position %d/6\n%d m to go\n" % [place, max(RACE_LENGTH - distance, 0)]
	else:
		info += "%.2f km\n" % (distance / 1000.0)
	hud.info.text = info + "Nitro %d%%" % int(nitro * 100)
	hud.speed.text = str(int(speed * 3.6))
	hud.gear.text = "km/h   Gear %d %s" % [gear, "M" if manual else "A"]

	if mode == 0 and lives <= 0:
		_finish("GAME OVER")
	elif mode == 1 and distance >= RACE_LENGTH:
		score += (7 - place) * 1000
		_finish("YOU WIN!" if place == 1 else "FINISHED %d/6" % place)

func _crash(car: Dictionary) -> void:
	sounds.crash.play()
	Input.vibrate_handheld(300)
	if mode == 0:
		lives -= 1
	speed *= 0.2
	safe_time = 2.0
	_place_traffic(car, -370.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_pause()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and event.physical_keycode == KEY_ESCAPE:
		_pause()

func _enter_tree() -> void:
	get_viewport().size_changed.connect(_layout)
