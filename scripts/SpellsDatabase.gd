extends Node

const SPELLS = {
	"smite": {
		"name": "Smite",
		"type": "damage",
		"damage": 2,
		"range": 9, # 18" approx
		"requires": "spirit",
		"cost": 1,
		"desc": "Deals 2 mortal damage within range."
	},
	"arcane_bolt": {
		"name": "Arcane Bolt",
		"type": "damage",
		"damage": 1,
		"range": 12,
		"requires": "brains",
		"cost": 1,
		"desc": "A magical bolt dealing 1 damage at long range."
	},
	"mystic_shield": {
		"name": "Mystic Shield",
		"type": "buff_save",
		"value": 1,
		"range": 6,
		"requires": "brains",
		"cost": 1,
		"desc": "Grants +1 armor save to target friendly unit for 1 round."
	},
	"shield_of_faith": {
		"name": "Shield of Faith",
		"type": "buff_hp",
		"value": 1,
		"range": 4,
		"requires": "spirit",
		"cost": 1,
		"desc": "Grants 1 temporary HP to target friendly unit."
	},
	"tactical_advance": {
		"name": "Tactical Advance",
		"type": "buff_speed",
		"value": 1,
		"range": 12,
		"requires": "commander",
		"cost": 0,
		"desc": "Boosts movement speed by 1 for the round."
	}
}

func get_spell(id: String) -> Dictionary:
	if SPELLS.has(id):
		return SPELLS[id].duplicate()
	return {}
