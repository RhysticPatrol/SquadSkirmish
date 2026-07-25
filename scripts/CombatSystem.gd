extends Node

# Simulates an attack from attacker to defender
# Returns a dictionary with the results: { "hits": int, "damage": int, "log": Array[String] }
static func resolve_attack(attacker: Unit, defender: Unit, weapon: Dictionary) -> Dictionary:
	var result = { "hits": 0, "damage": 0, "log": [] as Array[String] }
	
	var atk_stat = weapon["atk"] + floor(attacker.speed / 3.0) # Speed bonus (3 points = 1)
	var acc_stat = weapon["acc"] # Target number on a d6 (e.g., 4 means 4, 5, or 6 is a hit)
	
	# Brawn reduces recoil (for rifles etc) and adds str to melee
	var brawn_bonus = floor(attacker.brawn / 3.0)
	var str_stat = weapon["str"]
	if weapon.get("effect") == "melee":
		str_stat += brawn_bonus
	
	# Attack rolls
	var current_acc = acc_stat
	var hits = 0
	
	for i in range(atk_stat):
		var roll = randi() % 6 + 1
		result["log"].append("Attack roll %d: %d (Needs %d+)" % [i+1, roll, current_acc])
		if roll >= current_acc:
			hits += 1
			result["log"].append("-> Hit!")
		else:
			result["log"].append("-> Miss.")
			
		# Recoil effect logic
		if weapon.get("effect") == "recoil":
			# Recoil makes it harder, but brawn reduces this penalty
			var recoil_penalty = 1
			if brawn_bonus > 0:
				pass # Simplified mitigation for now
			current_acc = min(6, current_acc + 1)
	
	result["hits"] = hits
	
	if hits > 0:
		var def_save = defender.get_total_save()
		var unsaved_wounds = 0
		for h in range(hits):
			var save_roll = randi() % 6 + 1
			var needed_save = def_save
			# Pierce effect reduces save
			if weapon.get("effect") == "pierce":
				needed_save += 1 # Worse save
				
			result["log"].append("Defender save roll: %d (Needs %d+)" % [save_roll, needed_save])
			if save_roll >= needed_save:
				result["log"].append("-> Saved!")
			else:
				result["log"].append("-> Failed save.")
				unsaved_wounds += 1
		
		if unsaved_wounds > 0:
			var dmg_multiplier = 1
			if "blast" in weapon.get("keywords", []) and defender.is_swarm:
				dmg_multiplier = 2
				result["log"].append("Blast weapon deals extra damage to swarm!")
				
			var total_dmg = unsaved_wounds * weapon["dmg"] * dmg_multiplier
			defender.take_damage(total_dmg)
			result["damage"] = total_dmg
			result["log"].append("%s took %d damage!" % [defender.unit_name, total_dmg])
	
	return result
