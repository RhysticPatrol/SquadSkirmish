extends Node

# Gear slots: head, chest, legs, l_shoulder, r_shoulder, l_hand, r_hand, amulet, overwear

# Base gear database
const GEAR = {
	# --- WEAPONS (l_hand / r_hand) ---
	"rifle": {
		"name": "Rifle",
		"slot": "r_hand",
		"type": "weapon",
		"str": 4, "atk": 2, "acc": 4, "rng": 24, "dmg": 1,
		"effect": "recoil",
		"stats": { "brawn": 0, "brains": 0, "spirit": 0, "speed": 0, "endurance": 0 }
	},
	"handcannon": {
		"name": "Handcannon",
		"slot": "r_hand",
		"type": "weapon",
		"str": 8, "atk": 1, "acc": 4, "rng": 12, "dmg": 1,
		"effect": "pierce",
		"keywords": ["blast"],
		"stats": {}
	},
	"chainsword": {
		"name": "Chainsword",
		"slot": "r_hand",
		"type": "weapon",
		"str": 4, "atk": 3, "acc": 3, "rng": 1, "dmg": 1,
		"effect": "melee",
		"stats": { "brawn": 1 } # +1 raw brawn point
	},
	"combat_knife": {
		"name": "Combat Knife",
		"slot": "l_hand",
		"type": "weapon",
		"str": 3, "atk": 2, "acc": 3, "rng": 1, "dmg": 1,
		"effect": "melee",
		"stats": { "speed": 1 }
	},

	# --- ARMOR (chest, legs, head, shoulders, overwear) ---
	"power_chest": {
		"name": "Power Armor Chest",
		"slot": "chest",
		"type": "armor",
		"save": 4,
		"stats": { "endurance": 2, "brawn": 1 }
	},
	"power_legs": {
		"name": "Power Armor Legs",
		"slot": "legs",
		"type": "armor",
		"save": 4,
		"stats": { "endurance": 1, "speed": 1 }
	},
	"officer_hat": {
		"name": "Officer's Cap",
		"slot": "head",
		"type": "armor",
		"save": 6,
		"stats": { "brains": 2 }
	},
	"cloak": {
		"name": "Camo Cloak",
		"slot": "overwear",
		"type": "armor",
		"save": 5,
		"keywords": ["scouting"],
		"stats": { "speed": 2 }
	},
	
	# --- ACCESSORIES (amulet) ---
	"rosary": {
		"name": "Rosary",
		"slot": "amulet",
		"type": "accessory",
		"stats": { "spirit": 3 }
	},
	"relic_amulet": {
		"name": "Relic of the Ancients",
		"slot": "amulet",
		"type": "accessory",
		"stats": { "endurance": 5, "brawn": 5 },
		"is_relic": true,
		"effect": "regeneration"
	},
	
	# --- ENEMY GEAR ---
	"gauss_flayer": {
		"name": "Gauss Flayer",
		"slot": "r_hand",
		"type": "weapon",
		"str": 4, "atk": 2, "acc": 4, "rng": 24, "dmg": 1,
		"effect": "lethal",
		"stats": {}
	},
	"necrodermis_chest": {
		"name": "Necrodermis",
		"slot": "chest",
		"type": "armor",
		"save": 4,
		"stats": { "endurance": 3 }
	}
}

# --- CLASSES ---
# Initial stat block. Main chars get 3 HP, grunts 1 HP.
const CLASSES = {
	"soldier": {
		"brawn": 1, "brains": 0, "spirit": 0, "speed": 1, "endurance": 0
	},
	"rigger": {
		"brawn": 0, "brains": 1, "spirit": 0, "speed": 1, "endurance": 0
	},
	"wizard": {
		"brawn": 0, "brains": 1, "spirit": 2, "speed": 1, "endurance": 0
	}
}

static func get_gear(id: String) -> Dictionary:
	if not GEAR.has(id): return {}
	return GEAR[id].duplicate()
