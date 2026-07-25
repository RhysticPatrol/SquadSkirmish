class_name CharacterSheet extends Control

@onready var back_btn: Button = $VBoxContainer/Header/BackBtn
@onready var reset_btn: Button = $VBoxContainer/Header/ResetBtn
@onready var squad_name_edit: LineEdit = $VBoxContainer/Header/SquadNameEdit

@onready var unit_list: ItemList = $VBoxContainer/Content/UnitList
@onready var detail_panel: VBoxContainer = $VBoxContainer/Content/DetailPanel

@onready var unit_name_edit: LineEdit = detail_panel.get_node("NameHBox/UnitNameEdit")
@onready var level_label: Label = detail_panel.get_node("LevelLabel")
@onready var class_label: Label = detail_panel.get_node("ClassLabel")
@onready var unspent_label: Label = detail_panel.get_node("UnspentLabel")

@onready var stats_container: VBoxContainer = detail_panel.get_node("StatsContainer")

var selected_index: int = -1

func _ready():
	back_btn.pressed.connect(_on_back_pressed)
	reset_btn.pressed.connect(_on_reset_pressed)
	squad_name_edit.text_changed.connect(_on_squad_name_changed)
	unit_name_edit.text_changed.connect(_on_unit_name_changed)
	unit_list.item_selected.connect(_on_unit_selected)
	
	_refresh_ui()

func _refresh_ui():
	squad_name_edit.text = PlayerData.squad_name
	unit_list.clear()
	for unit in PlayerData.squad:
		unit_list.add_item("%s (Lvl %d %s)" % [unit["name"], unit.get("level", 1), unit["class_id"].capitalize()])
		
	if selected_index >= 0 and selected_index < PlayerData.squad.size():
		unit_list.select(selected_index)
		_populate_details(selected_index)
	else:
		detail_panel.hide()

func _on_unit_selected(index: int):
	selected_index = index
	_populate_details(index)

func _populate_details(index: int):
	detail_panel.show()
	var unit = PlayerData.squad[index]
	
	unit_name_edit.text = unit["name"]
	class_label.text = "Class: %s" % unit["class_id"].capitalize()
	
	var lvl = unit.get("level", 1)
	var loyalty = "Civilian Class"
	if lvl >= 10: loyalty = "Knight Class"
	elif lvl >= 5: loyalty = "Warrior Class"
	
	level_label.text = "Level: %d | XP: %d | Rank: %s" % [lvl, unit.get("xp", 0), loyalty]
	unspent_label.text = "Unspent Points: %d" % unit.get("unspent_points", 0)
	
	for child in stats_container.get_children():
		child.queue_free()
		
	var stats = ["brawn", "brains", "spirit", "speed", "endurance"]
	for stat in stats:
		var hbox = HBoxContainer.new()
		
		var label = Label.new()
		var base = 0
		if StatsDatabase.CLASSES.has(unit["class_id"]):
			base = StatsDatabase.CLASSES[unit["class_id"]].get(stat, 0)
		var alloc = unit.get("allocated_stats", {}).get(stat, 0)
		label.text = "%s: %d (Base %d + Alloc %d)" % [stat.capitalize(), base + alloc, base, alloc]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		var add_btn = Button.new()
		add_btn.text = "+"
		add_btn.disabled = unit.get("unspent_points", 0) <= 0
		add_btn.pressed.connect(_on_stat_add.bind(index, stat))
		
		hbox.add_child(label)
		hbox.add_child(add_btn)
		stats_container.add_child(hbox)

func _on_stat_add(unit_index: int, stat: String):
	var unit = PlayerData.squad[unit_index]
	if unit.get("unspent_points", 0) > 0:
		unit["unspent_points"] -= 1
		if not unit.has("allocated_stats"):
			unit["allocated_stats"] = { "brawn": 0, "brains": 0, "spirit": 0, "speed": 0, "endurance": 0 }
		unit["allocated_stats"][stat] += 1
		_refresh_ui()

func _on_squad_name_changed(new_text: String):
	PlayerData.squad_name = new_text

func _on_unit_name_changed(new_text: String):
	if selected_index >= 0:
		PlayerData.squad[selected_index]["name"] = new_text
		unit_list.set_item_text(selected_index, "%s (Lvl %d %s)" % [new_text, PlayerData.squad[selected_index].get("level", 1), PlayerData.squad[selected_index]["class_id"].capitalize()])

func _on_reset_pressed():
	PlayerData.reset_campaign()
	selected_index = -1
	_refresh_ui()

func _on_back_pressed():
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
