extends VBoxContainer
## Shared-tree screen. The owner handles currency, persistence and purchases.
signal node_action(id: String, button: int)
signal gem_action(socket_id: String, uid: String)
signal back_requested

const Catalog := preload("res://scripts/talents/talent_catalog.gd")
const Canvas := preload("res://scripts/talents/talent_canvas.gd")
const Gems := preload("res://scripts/talents/gem_rules.gd")
const Balance := preload("res://scripts/balance/combat_balance.gd")
var graph := Catalog.build()
var canvas: Control
var info: Label
var wallet: Label
var hero := "zombie"
var owned: Array = []
var sockets: Dictionary = {}
var inventory: Array = []
var popup: PopupMenu
var popup_socket := ""
var popup_uids: Array = []

func label_with(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label

func button_with(parent: Control, text_value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size.y = 36
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _ready() -> void:
	add_theme_constant_override("separation", 6)
	label_with("ДРЕВО ТАЛАНТОВ", 24, Color("e4e6d9"))
	wallet = label_with("", 15, Color("d5c293"))
	info = label_with("", 15, Color("d4d9ca"))
	info.custom_minimum_size.y = 46
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	canvas = Canvas.new()
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.custom_minimum_size = Vector2(0, 180)
	canvas.node_clicked.connect(func(id: String, button: int): node_action.emit(id, button))
	canvas.node_hovered.connect(show_node)
	add_child(canvas)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 14)
	add_child(footer)
	var help := Label.new()
	help.text = "ЛКМ — открыть / вставить гем   ·   ПКМ — вернуть   ·   Колесо — масштаб   ·   Тяни — перемещение"
	help.add_theme_font_size_override("font_size", 12)
	help.add_theme_color_override("font_color", Color("aeb6a7"))
	footer.add_child(help)
	button_with(footer, "Назад", func(): back_requested.emit())
	popup = PopupMenu.new()
	add_child(popup)
	popup.id_pressed.connect(on_gem_pressed)
	show_node("")

func refresh(character: String, allocation: Array, equipped: Dictionary, gems: Array, xp: int) -> void:
	hero = character
	owned = allocation.duplicate()
	sockets = equipped.duplicate()
	inventory = gems.duplicate()
	if is_instance_valid(wallet):
		wallet.text = "Распределение · %s · Мета-опыт: %d" % ["Зомби" if hero == "zombie" else "Летучая мышь", xp]
	if is_instance_valid(canvas): canvas.configure(hero, owned, sockets)
	if is_instance_valid(info): show_node("")

func notice(message: String) -> void:
	if is_instance_valid(info): info.text = message

func show_node(id: String) -> void:
	if not is_instance_valid(info): return
	if id.is_empty() or not graph["nodes"].has(id):
		info.text = "Нажми на начало героя для смены распределения. Зелёные узлы — зомби, фиолетовые — мышь, золотые — общие."
		return
	var node: Dictionary = graph["nodes"][id]
	var owner := String(node.get("owner", "shared"))
	var parts: PackedStringArray = []
	parts.append({"zombie":"Зомби", "bat":"Летучая мышь", "shared":"Общий узел"}.get(owner, "Общий узел"))
	if not String(node.get("detail", "")).is_empty(): parts.append(String(node["detail"]))
	for mod in node.get("mods", []):
		parts.append(Balance.describe(mod, float(mod.get("value", 0.0))))
	if sockets.has(id):
		var gem := Gems.find_gem(inventory, String(sockets[id]))
		if not gem.is_empty(): parts.append("Гем: " + String(gem.get("name", "")))
	var status := "Начало · нажми для выбора" if String(node["type"]) == "start" else ("%d мета-опыта" % int(node["cost"]))
	if owned.has(id): status = "Открыт"
	info.text = "%s · %s\n%s" % [String(node["name"]), status, "  |  ".join(parts)]

func choose_gem(socket_id: String) -> void:
	popup_socket = socket_id
	popup.clear()
	popup_uids.clear()
	if sockets.has(socket_id):
		popup.add_item("Извлечь гем", 0)
		popup_uids.append("")
	for gem in inventory:
		var uid := String(gem.get("uid", ""))
		if Gems.used_by({"current": sockets}, uid) or bool(gem.get("in_use", false)): continue
		var details: PackedStringArray = []
		for mod in gem.get("mods", []):
			details.append(Balance.describe(mod, float(mod.get("value", 0.0))))
		var text_value := "%s · %s · ур. %d · %s" % [String(gem.get("name", "")), String(Gems.RARITY_NAMES.get(String(gem.get("rarity", "")), "")), int(gem.get("level", 1)), details[0] if not details.is_empty() else ""]
		popup.add_item(text_value, popup_uids.size())
		popup.set_item_tooltip(popup.get_item_count() - 1, "\n".join(details))
		popup_uids.append(uid)
	if popup_uids.is_empty():
		popup.add_item("Нет свободных гемов", -1)
		popup.set_item_disabled(0, true)
	popup.position = Vector2i(get_screen_position() + get_local_mouse_position())
	popup.popup()

func on_gem_pressed(id: int) -> void:
	if id >= 0 and id < popup_uids.size():
		gem_action.emit(popup_socket, String(popup_uids[id]))
