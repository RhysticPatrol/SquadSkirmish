class_name HUD extends CanvasLayer

var main: Main

var turn_label: Label
var round_label: Label
var score_label: Label
var selection_label: Label
var combat_log: TextEdit
var end_turn_button: Button
var spell_dropdown: OptionButton
var cast_button: Button

func setup(m: Main):
	main = m
	_create_ui()
	update_turn_info()

func _create_ui():
	# Top bar
	var hbox = HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(hbox)
	
	turn_label = Label.new()
	hbox.add_child(turn_label)
	
	round_label = Label.new()
	round_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hbox.add_child(round_label)
	
	score_label = Label.new()
	hbox.add_child(score_label)
	
	# Bottom bar
	var bottom_hbox = HBoxContainer.new()
	bottom_hbox.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_hbox.position.y -= 150 # Make room at bottom
	add_child(bottom_hbox)
	
	selection_label = Label.new()
	selection_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selection_label.text = "Select a unit"
	bottom_hbox.add_child(selection_label)
	
	end_turn_button = Button.new()
	end_turn_button.text = "End Turn / Pass"
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	bottom_hbox.add_child(end_turn_button)
	
	spell_dropdown = OptionButton.new()
	spell_dropdown.hide()
	bottom_hbox.add_child(spell_dropdown)
	
	cast_button = Button.new()
	cast_button.text = "Cast Spell"
	cast_button.hide()
	cast_button.pressed.connect(_on_cast_pressed)
	bottom_hbox.add_child(cast_button)
	
	# Combat log overlay
	combat_log = TextEdit.new()
	combat_log.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	combat_log.custom_minimum_size = Vector2(300, 400)
	combat_log.position = Vector2(get_viewport().size.x - 300, 100)
	combat_log.editable = false
	add_child(combat_log)

func update_turn_info():
	turn_label.text = "Player Turn" if TurnManager.current_team == Unit.Team.PLAYER else "Enemy Turn"
	round_label.text = "Round: %d / %d" % [TurnManager.current_round, TurnManager.max_rounds]
	score_label.text = "Score: %d - %d" % [TurnManager.player_score, TurnManager.enemy_score]
	
	end_turn_button.disabled = (TurnManager.current_team != Unit.Team.PLAYER)

func update_selection(unit: Unit):
	if unit:
		var wpn = unit.get_active_weapon()
		var w_name = wpn.get("name", "None")
		var hp = unit.hp
		var max_hp = unit.max_hp
		selection_label.text = "%s | HP: %d/%d | Wpn: %s" % [unit.unit_name, hp, max_hp, w_name]
		
		_update_spells(unit)
	else:
		selection_label.text = "Select a unit"
		spell_dropdown.hide()
		cast_button.hide()

func _update_spells(unit: Unit):
	spell_dropdown.clear()
	var has_spells = false
	var has_combat_spells = false
	var has_command_actions = false
	
	# Determine spells based on stats
	for spell_id in SpellsDatabase.SPELLS.keys():
		var spell = SpellsDatabase.SPELLS[spell_id]
		var req_stat = spell.get("requires", "")
		if req_stat == "spirit" and unit.spirit >= 1:
			spell_dropdown.add_item(spell["name"])
			spell_dropdown.set_item_metadata(spell_dropdown.item_count - 1, spell_id)
			has_spells = true
			has_combat_spells = true
		elif req_stat == "brains" and unit.brains >= 1:
			spell_dropdown.add_item(spell["name"])
			spell_dropdown.set_item_metadata(spell_dropdown.item_count - 1, spell_id)
			has_spells = true
			has_combat_spells = true
		elif req_stat == "commander" and unit.team == Unit.Team.PLAYER and unit.unit_name == "Commander" and not TurnManager.commander_action_used:
			spell_dropdown.add_item(spell["name"])
			spell_dropdown.set_item_metadata(spell_dropdown.item_count - 1, spell_id)
			has_spells = true
			has_command_actions = true
			
	if has_spells and TurnManager.current_team == Unit.Team.PLAYER and not unit.has_acted:
		if TurnManager.current_phase == TurnManager.Phase.COMBAT or has_command_actions:
			spell_dropdown.show()
			cast_button.show()
			return
			
	spell_dropdown.hide()
	cast_button.hide()

func show_message(msg: String):
	print(msg)
	combat_log.text += msg + "\n"
	combat_log.scroll_vertical = combat_log.get_line_count()

func show_combat_log(log_entries: Array):
	for entry in log_entries:
		combat_log.text += entry + "\n"
	combat_log.text += "-----\n"
	combat_log.scroll_vertical = combat_log.get_line_count()

func _on_end_turn_pressed():
	if TurnManager.current_team == Unit.Team.PLAYER:
		TurnManager.end_turn()

func _on_cast_pressed():
	if spell_dropdown.get_selected_id() >= 0:
		var spell_id = spell_dropdown.get_item_metadata(spell_dropdown.get_selected_id())
		main.enter_spell_targeting(spell_id)
