extends Control
## Interactive view of the shared passive graph.
signal node_clicked(id: String, button: int)
signal node_hovered(id: String)

const Catalog := preload("res://scripts/talents/talent_catalog.gd")
const TreeArt := preload("res://assets/talents_background.svg")
var graph := Catalog.build()
var links := Catalog.adjacency(graph["edges"])
var hero := "zombie"
var owned: Array = []
var sockets: Dictionary = {}
var hovered := ""
var zoom := 1.0
var pan := Vector2.ZERO
var dragging := false
var drag_button := 0
var press_position := Vector2.ZERO
var last_position := Vector2.ZERO
var moved := false
var user_moved := false
var previous_size := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	resized.connect(on_canvas_resized)
	on_canvas_resized()

func on_canvas_resized() -> void:
	if size.x < 10 or size.y < 10: return
	if not user_moved:
		zoom = clampf(minf((size.x - 56.0) / 2400.0, (size.y - 42.0) / 920.0), 0.18, 1.5)
		pan = size * 0.5
	else:
		pan += (size - previous_size) * 0.5
	previous_size = size
	queue_redraw()

func configure(character: String, allocated: Array, equipped: Dictionary) -> void:
	hero = character
	owned = allocated.duplicate()
	sockets = equipped.duplicate()
	queue_redraw()

func point(id: String) -> Vector2:
	return pan + Vector2(graph["nodes"][id]["pos"]) * Vector2(1.55, 1.0) * zoom

func radius(kind: String) -> float:
	match kind:
		"start": return 24.0
		"keystone": return 21.0
		"notable": return 15.0
		"socket": return 14.0
		_: return 8.0

func screen_radius(id: String) -> float:
	return maxf(4.0, radius(String(graph["nodes"][id]["type"])) * zoom)

func hit_test(p: Vector2) -> String:
	var best := ""
	var distance := INF
	for id in graph["nodes"]:
		var d := point(id).distance_to(p)
		if d <= maxf(9.0, screen_radius(id) + 3.0) and d < distance:
			best = id
			distance = d
	return best

func update_hover(p: Vector2) -> void:
	var id := hit_test(p)
	if id != hovered:
		hovered = id
		node_hovered.emit(id)
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			user_moved = true
			var old := zoom
			zoom = clampf(zoom * (1.15 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), 0.18, 2.5)
			pan = b.position - (b.position - pan) * (zoom / old)
			update_hover(b.position)
			queue_redraw()
			accept_event()
		elif b.button_index == MOUSE_BUTTON_RIGHT and b.pressed:
			var id := hit_test(b.position)
			if not id.is_empty(): node_clicked.emit(id, MOUSE_BUTTON_RIGHT)
			accept_event()
		elif b.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			if b.pressed:
				dragging = true
				drag_button = b.button_index
				press_position = b.position
				last_position = b.position
				moved = false
			elif dragging and drag_button == b.button_index:
				dragging = false
				if not moved and drag_button == MOUSE_BUTTON_LEFT:
					var id := hit_test(b.position)
					if not id.is_empty(): node_clicked.emit(id, MOUSE_BUTTON_LEFT)
			accept_event()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if dragging:
			if motion.position.distance_to(press_position) > 5.0: moved = true
			if moved:
				user_moved = true
				pan += motion.position - last_position
				last_position = motion.position
				queue_redraw()
		update_hover(motion.position)

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		hovered = ""
		node_hovered.emit("")
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("101917"))
	var art_size := Vector2(1280, 720) * maxf(size.x / 1280.0, size.y / 720.0)
	draw_texture_rect(TreeArt, Rect2((size - art_size) * 0.5, art_size), false, Color(1, 1, 1, 0.26))
	draw_rect(Rect2(Vector2.ZERO, size), Color("101917", 0.38))
	var start: String = Catalog.STARTS[hero]
	var allowed := owned.duplicate()
	var available_paths := Catalog.paths(links, start, allowed)
	var path: Array = []
	if not hovered.is_empty():
		path = Catalog.route(links, start, owned, hovered, graph["nodes"])
	for pair in graph["edges"]:
		var a := String(pair[0])
		var b := String(pair[1])
		var lit := available_paths.has(a) and available_paths.has(b)
		var highlighted := false
		for i in range(1, path.size()):
			if (path[i-1] == a and path[i] == b) or (path[i-1] == b and path[i] == a):
				highlighted = true
				break
		var col := Color("778459") if lit else Color("37453c")
		if highlighted: col = Color("e4c57c")
		draw_line(point(a), point(b), col, 3.0 if highlighted else 1.5, true)
	var font := ThemeDB.fallback_font
	for id in graph["nodes"]:
		var data: Dictionary = graph["nodes"][id]
		var kind := String(data["type"])
		var p := point(id)
		var r := screen_radius(id)
		var active := available_paths.has(id)
		var can_take := Catalog.can_buy(links, start, owned, id, graph["nodes"])
		var permitted := Catalog.is_allowed(graph["nodes"], start, id)
		var owner := String(data.get("owner", "shared"))
		var tint := Color("d2b579") if owner == "shared" else (Color("85aa83") if owner == "zombie" else Color("a99aca"))
		if kind == "socket": tint = Color("7898af")
		if id == start: tint = Color("e2be75")
		elif not permitted: tint = tint.darkened(0.52)
		if active:
			draw_circle(p, r + 4.0, Color(tint, 0.20))
			draw_circle(p, r + 2.0, Color(tint, 0.42))
		draw_circle(p, r, tint if active else Color("26322c"))
		draw_arc(p, r, 0, TAU, 40, tint if active or can_take or kind != "small" else Color("536156"), 2.0 if kind != "small" else 1.2, true)
		if kind in ["keystone","start"]:
			draw_arc(p, r + 3.0, 0, TAU, 40, tint, 1.3, true)
		if kind == "socket":
			draw_circle(p, r * 0.45, Color("d9b4e8") if sockets.has(id) else Color("101917"))
		if id == hovered:
			draw_arc(p, r + 5.0, 0, TAU, 40, Color("f6dc95"), 2.0, true)
		if kind == "start" or (zoom >= 0.38 and kind in ["notable","keystone"]):
			var label := String(data["name"])
			var font_size := 13 if kind == "start" else 11
			var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			var baseline := -r - 6.0 if id in ["n5","n6"] else r + 15.0
			var text_pos := p + Vector2(-text_size.x * 0.5, baseline)
			draw_rect(Rect2(text_pos - Vector2(3, font.get_ascent(font_size)), Vector2(text_size.x + 6, font.get_height(font_size))), Color("101917", 0.90))
			draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("dfd5b7"))
