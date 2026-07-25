class_name SquadEditor extends Control

@onready var back_btn: Button = $VBoxContainer/Header/BackBtn
@onready var unit_list: ItemList = $VBoxContainer/UnitList
@onready var gear_list: VBoxContainer = $VBoxContainer/GearPanel/Scroll/GearList

var selected_index: int = -1

func _ready():
	back_btn.pressed.connect(_on_back_pressed)
	unit_list.item_selected.connect(_on_unit_selected)
	_populate_units()

func _populate_units():
	unit_list.clear()
	for unit in PlayerData.squad:
		var txt = "%s (%s)" % [unit["name"], unit["class_id"].capitalize()]
		unit_list.add_item(txt)

func _on_unit_selected(index: int):
	selected_index = index
	_populate_gear(index)

func _populate_gear(index: int):
	# Clear previous
	for child in gear_list.get_children():
		child.queue_free()
		
	var unit_data = PlayerData.squad[index]
	var gear_slots = ["head", "chest", "legs", "l_shoulder", "r_shoulder", "l_hand", "r_hand", "amulet", "overwear"]
	
	for slot in gear_slots:
		var hbox = HBoxContainer.new()
		var label = Label.new()
		label.text = slot.capitalize() + ": "
		label.custom_minimum_size = Vector2(100, 0)
		
		var val_btn = Button.new()
		val_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var current_gear = unit_data.get("gear", {}).get(slot, "None")
		
		if current_gear != "None":
			var item = StatsDatabase.get_gear(current_gear)
			val_btn.text = item.get("name", current_gear)
		else:
			val_btn.text = "None"
			
		val_btn.pressed.connect(_cycle_gear.bind(index, slot))
			
		hbox.add_child(label)
		hbox.add_child(val_btn)
		gear_list.add_child(hbox)

func _cycle_gear(unit_index: int, slot: String):
	var unit_data = PlayerData.squad[unit_index]
	var current_gear = unit_data.get("gear", {}).get(slot, "None")
	
	# Gather valid items for this slot
	var valid_items = ["None"]
	for item_id in StatsDatabase.GEAR.keys():
		if StatsDatabase.GEAR[item_id].get("slot") == slot:
			valid_items.append(item_id)
			
	# Find current index
	var current_idx = valid_items.find(current_gear)
	var next_idx = (current_idx + 1) % valid_items.size()
	var next_gear = valid_items[next_idx]
	
	if not unit_data.has("gear"):
		unit_data["gear"] = {}
		
	if next_gear == "None":
		unit_data["gear"].erase(slot)
	else:
		unit_data["gear"][slot] = next_gear
		
	# Refresh UI
	_populate_gear(unit_index)

func _on_back_pressed():
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
