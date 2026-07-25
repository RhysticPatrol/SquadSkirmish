class_name MainMenu extends Control

@onready var squad_btn: Button = $VBoxContainer/SquadBtn
@onready var char_sheet_btn: Button = $VBoxContainer/CharSheetBtn
@onready var skirmish_btn: Button = $VBoxContainer/SkirmishBtn

func _ready():
	squad_btn.pressed.connect(_on_squad_pressed)
	char_sheet_btn.pressed.connect(_on_char_sheet_pressed)
	skirmish_btn.pressed.connect(_on_skirmish_pressed)

func _on_squad_pressed():
	get_tree().change_scene_to_file("res://scenes/SquadEditor.tscn")

func _on_char_sheet_pressed():
	get_tree().change_scene_to_file("res://scenes/CharacterSheet.tscn")

func _on_skirmish_pressed():
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
