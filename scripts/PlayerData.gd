extends Node

# We store the squad configuration here.
# A unit dict looks like: { "name": String, "class_id": String, "is_main": bool, "gear": Dictionary }
# Gear dictionary maps slot name to item id string (e.g., "r_hand": "rifle")

var squad_name: String = "Vanguard Cell"
var squad: Array[Dictionary] = []

func _ready():
	_create_default_squad()

func reset_campaign():
	_create_default_squad()

func _create_default_squad():
	squad.clear()
	squad_name = "Vanguard Cell"
	# 1. Main Character
	squad.append({
		"name": "Commander",
		"class_id": "soldier",
		"is_main": true,
		"size": 1,
		"level": 1,
		"xp": 0,
		"unspent_points": 0,
		"allocated_stats": { "brawn": 0, "brains": 0, "spirit": 0, "speed": 0, "endurance": 0 },
		"gear": {
			"r_hand": "rifle",
			"chest": "power_chest",
			"amulet": "rosary"
		}
	})
	
	# 2. Squadmate 1
	squad.append({
		"name": "Veteran",
		"class_id": "soldier",
		"is_main": false,
		"size": 1,
		"level": 1,
		"xp": 0,
		"unspent_points": 0,
		"allocated_stats": { "brawn": 0, "brains": 0, "spirit": 0, "speed": 0, "endurance": 0 },
		"gear": {
			"r_hand": "handcannon",
			"l_hand": "combat_knife",
			"legs": "power_legs"
		}
	})
	
	# 3. Squadmate 2
	squad.append({
		"name": "Rigger",
		"class_id": "rigger",
		"is_main": false,
		"size": 1,
		"level": 1,
		"xp": 0,
		"unspent_points": 0,
		"allocated_stats": { "brawn": 0, "brains": 0, "spirit": 0, "speed": 0, "endurance": 0 },
		"gear": {
			"r_hand": "rifle",
			"head": "officer_hat",
			"overwear": "cloak"
		}
	})
	
	# 4. Reserve 1
	squad.append({
		"name": "Reserve Guard",
		"class_id": "soldier",
		"is_main": false,
		"size": 1,
		"level": 1,
		"xp": 0,
		"unspent_points": 0,
		"allocated_stats": { "brawn": 0, "brains": 0, "spirit": 0, "speed": 0, "endurance": 0 },
		"gear": { "r_hand": "chainsword", "chest": "power_chest" }
	})
	
	# 5. Reserve 2
	squad.append({
		"name": "Mystic",
		"class_id": "wizard",
		"is_main": false,
		"size": 1,
		"level": 1,
		"xp": 0,
		"unspent_points": 0,
		"allocated_stats": { "brawn": 0, "brains": 0, "spirit": 0, "speed": 0, "endurance": 0 },
		"gear": { "r_hand": "rifle", "amulet": "relic_amulet" }
	})

func add_skirmish_rewards(xp_amount: int):
	for unit in squad:
		unit["xp"] += xp_amount
		# 100 XP per level
		var next_level_xp = unit["level"] * 100
		while unit["xp"] >= next_level_xp:
			unit["xp"] -= next_level_xp
			unit["level"] += 1
			unit["unspent_points"] += 1
			next_level_xp = unit["level"] * 100
