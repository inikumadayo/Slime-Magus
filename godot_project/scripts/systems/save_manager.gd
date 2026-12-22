extends RefCounted

## Upgrade #11 + Tahap 2 Ekspansi A & E:
## Sistem Save RPG Lengkap (user://save_data.json):
## - Rekor Stage (Best Time, Stars, Rank, Hard Clears)
## - Dompet Koin Permanen (untuk belanja di Toko Barnaby!)
## - Upgrade Permanen (Max HP, Arcane Power, Agility Cooldown)
## - 5 Skin Topi & Slime (Classic, Ember, Royal Gold, Void, Sakura)
## - 8 Trofi / Achievement permanen!

const SAVE_PATH := "user://save_data.json"

static var start_in_boss_rush: bool = false

const SKINS: Dictionary = {
	"classic": {
		"name": "Classic Teal",
		"cost": 0,
		"jelly": Color(0.18, 0.85, 0.82, 1.0),
		"stone": Color(0.46, 0.48, 0.56, 1.0),
		"wisp": Color(0.48, 0.88, 1.0, 1.0),
		"hat": Color(0.28, 0.18, 0.58, 1.0),
		"band": Color(0.96, 0.78, 0.24, 1.0),
	},
	"ember": {
		"name": "Ember Crimson",
		"cost": 30,
		"jelly": Color(0.96, 0.36, 0.24, 1.0),
		"stone": Color(0.42, 0.28, 0.28, 1.0),
		"wisp": Color(1.0, 0.62, 0.28, 1.0),
		"hat": Color(0.48, 0.1, 0.14, 1.0),
		"band": Color(1.0, 0.82, 0.26, 1.0),
	},
	"gold": {
		"name": "Royal Gold",
		"cost": 60,
		"jelly": Color(1.0, 0.82, 0.26, 1.0),
		"stone": Color(0.62, 0.54, 0.34, 1.0),
		"wisp": Color(1.0, 0.94, 0.55, 1.0),
		"hat": Color(0.16, 0.22, 0.52, 1.0),
		"band": Color(1.0, 0.9, 0.42, 1.0),
	},
	"void": {
		"name": "Void Amethyst",
		"cost": 80,
		"jelly": Color(0.68, 0.32, 0.98, 1.0),
		"stone": Color(0.3, 0.24, 0.42, 1.0),
		"wisp": Color(0.82, 0.54, 1.0, 1.0),
		"hat": Color(0.14, 0.08, 0.24, 1.0),
		"band": Color(0.32, 0.96, 0.95, 1.0),
	},
	"sakura": {
		"name": "Sakura Blossom",
		"cost": 100,
		"jelly": Color(1.0, 0.56, 0.78, 1.0),
		"stone": Color(0.62, 0.5, 0.58, 1.0),
		"wisp": Color(1.0, 0.78, 0.92, 1.0),
		"hat": Color(0.56, 0.18, 0.38, 1.0),
		"band": Color(1.0, 0.92, 0.62, 1.0),
	},
}

const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_clear", "title": "Penakluk Menara", "desc": "Tamatkan Stage 1-1 Menara Reruntuhan Malam."},
	{"id": "star_hunter", "title": "Pemburu Bintang", "desc": "Kumpulkan semua 3/3 Star Piece dalam satu run."},
	{"id": "rank_s", "title": "Slime Legendaris", "desc": "Raih Peringkat RANK S pada layar Stage Clear."},
	{"id": "hard_slayer", "title": "Penakluk Hard Mode", "desc": "Kalahkan Archmage dalam Mode Boss Rematch (Hard)."},
	{"id": "mimic_slayer", "title": "Pembasmi Mimic", "desc": "Temukan dan kalahkan Peti Mimic rahasia di Zona 2."},
	{"id": "rich_slime", "title": "Slime Sultan", "desc": "Kumpulkan total 100+ Koin Emas di dompet."},
	{"id": "fashion_hat", "title": "Kolektor Topi", "desc": "Beli minimal 1 Skin Topi & Slime di Toko Barnaby."},
	{"id": "master_upgrade", "title": "Penyihir Agung", "desc": "Beli minimal 3 tingkat Upgrade permanen di Toko Barnaby."},
	{"id": "forest_champion", "title": "Penakluk Hutan Kabut", "desc": "Kalahkan Iron Dread Knight & tamatkan Stage 1-2 Hutan Kabut!"},
	{"id": "citadel_legend", "title": "Legenda Kristal Beku", "desc": "Kalahkan Final Boss Lord Malakor & selamatkan Desa Eldergrove!"},
]


static func _default_data() -> Dictionary:
	return {
		"clears": 0,
		"stage2_clears": 0,
		"stage3_clears": 0,
		"intro_seen": false,
		"best_time_sec": 0.0,
		"best_stars": 0,
		"best_coins": 0,
		"best_rank": "-",
		"hard_clears": 0,
		"wallet_coins": 50, # Modal awal 50 koin supaya pemain bisa langsung coba Toko Barnaby!
		"hp_level": 0,
		"power_level": 0,
		"agility_level": 0,
		"unlocked_skins": ["classic"],
		"equipped_skin": "classic",
		"achievements": [],
	}


static func load_record() -> Dictionary:
	var data: Dictionary = _default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return data
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return data
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		var d: Dictionary = parsed
		for k in data.keys():
			if d.has(k):
				data[k] = d[k]
		data["clears"] = int(data["clears"])
		data["stage2_clears"] = int(data["stage2_clears"])
		data["stage3_clears"] = int(data["stage3_clears"])
		data["intro_seen"] = bool(data["intro_seen"])
		data["best_time_sec"] = float(data["best_time_sec"])
		data["best_stars"] = int(data["best_stars"])
		data["best_coins"] = int(data["best_coins"])
		data["best_rank"] = String(data["best_rank"])
		data["hard_clears"] = int(data["hard_clears"])
		data["wallet_coins"] = int(data["wallet_coins"])
		data["hp_level"] = clampi(int(data["hp_level"]), 0, 2)
		data["power_level"] = clampi(int(data["power_level"]), 0, 2)
		data["agility_level"] = clampi(int(data["agility_level"]), 0, 2)
		data["equipped_skin"] = String(data["equipped_skin"])
		if not SKINS.has(data["equipped_skin"]):
			data["equipped_skin"] = "classic"
		if not (data["unlocked_skins"] is Array):
			data["unlocked_skins"] = ["classic"]
		if not (data["achievements"] is Array):
			data["achievements"] = []
	return data


static func save_record(data: Dictionary) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


static func is_stage2_unlocked() -> bool:
	return int(load_record().get("clears", 0)) > 0


static func is_stage3_unlocked() -> bool:
	return int(load_record().get("stage2_clears", 0)) > 0


static func reset_progress() -> void:
	save_record(_default_data())


static func mark_intro_seen() -> void:
	var data: Dictionary = load_record()
	data["intro_seen"] = true
	save_record(data)


static func record_stage2_clear(coins_bonus: int = 45) -> Array[String]:
	var data: Dictionary = load_record()
	data["stage2_clears"] = int(data["stage2_clears"]) + 1
	data["wallet_coins"] = int(data["wallet_coins"]) + coins_bonus
	var new_achs: Array[String] = []
	if _try_grant_achievement(data, "forest_champion"):
		new_achs.append("forest_champion")
	if int(data["wallet_coins"]) >= 100 and _try_grant_achievement(data, "rich_slime"):
		new_achs.append("rich_slime")
	save_record(data)
	return new_achs


static func record_stage3_clear(coins_bonus: int = 60) -> Array[String]:
	var data: Dictionary = load_record()
	data["stage3_clears"] = int(data["stage3_clears"]) + 1
	data["wallet_coins"] = int(data["wallet_coins"]) + coins_bonus
	var new_achs: Array[String] = []
	if _try_grant_achievement(data, "citadel_legend"):
		new_achs.append("citadel_legend")
	if int(data["wallet_coins"]) >= 100 and _try_grant_achievement(data, "rich_slime"):
		new_achs.append("rich_slime")
	save_record(data)
	return new_achs


static func add_wallet_coins(amount: int) -> Array[String]:
	if amount <= 0:
		return []
	var data: Dictionary = load_record()
	data["wallet_coins"] = int(data["wallet_coins"]) + amount
	var unlocked_now: Array[String] = []
	if int(data["wallet_coins"]) >= 100:
		if _try_grant_achievement(data, "rich_slime"):
			unlocked_now.append("rich_slime")
	save_record(data)
	return unlocked_now


static func unlock_achievement(ach_id: String) -> bool:
	var data: Dictionary = load_record()
	if _try_grant_achievement(data, ach_id):
		save_record(data)
		return true
	return false


static func _try_grant_achievement(data: Dictionary, ach_id: String) -> bool:
	var list: Array = data["achievements"] as Array
	if not list.has(ach_id):
		list.append(ach_id)
		data["achievements"] = list
		return true
	return false


static func get_achievement_info(ach_id: String) -> Dictionary:
	for a in ACHIEVEMENTS:
		if String(a["id"]) == ach_id:
			return a
	return {"id": ach_id, "title": ach_id, "desc": ""}


static func get_upgrade_cost(upgrade_key: String, current_level: int) -> int:
	match upgrade_key:
		"hp_level":
			return 40 if current_level == 0 else 80
		"power_level":
			return 50 if current_level == 0 else 100
		"agility_level":
			return 45 if current_level == 0 else 90
	return 999


static func buy_upgrade(upgrade_key: String) -> Dictionary:
	var data: Dictionary = load_record()
	var cur_lvl: int = int(data.get(upgrade_key, 0))
	if cur_lvl >= 2:
		return {"ok": false, "msg": "Sudah mencapai Level Maksimal!"}
	var cost: int = get_upgrade_cost(upgrade_key, cur_lvl)
	var wallet: int = int(data["wallet_coins"])
	if wallet < cost:
		return {"ok": false, "msg": "Koin kurang! Butuh %d Koin." % cost}
	data["wallet_coins"] = wallet - cost
	data[upgrade_key] = cur_lvl + 1
	var total_upg: int = int(data["hp_level"]) + int(data["power_level"]) + int(data["agility_level"])
	var ach_unlocked: String = ""
	if total_upg >= 3 and _try_grant_achievement(data, "master_upgrade"):
		ach_unlocked = "master_upgrade"
	save_record(data)
	return {"ok": true, "msg": "Upgrade berhasil ke Lv.%d!" % (cur_lvl + 1), "achievement": ach_unlocked}


static func buy_or_equip_skin(skin_id: String) -> Dictionary:
	if not SKINS.has(skin_id):
		return {"ok": false, "msg": "Skin tidak ditemukan."}
	var data: Dictionary = load_record()
	var owned: Array = data["unlocked_skins"] as Array
	var skin_info: Dictionary = SKINS[skin_id]
	var ach_unlocked: String = ""
	if not owned.has(skin_id):
		var cost: int = int(skin_info["cost"])
		var wallet: int = int(data["wallet_coins"])
		if wallet < cost:
			return {"ok": false, "msg": "Koin kurang! Butuh %d Koin." % cost}
		data["wallet_coins"] = wallet - cost
		owned.append(skin_id)
		data["unlocked_skins"] = owned
		if _try_grant_achievement(data, "fashion_hat"):
			ach_unlocked = "fashion_hat"
	data["equipped_skin"] = skin_id
	save_record(data)
	return {"ok": true, "msg": "Kostum %s dipakai!" % String(skin_info["name"]), "achievement": ach_unlocked}


static func get_equipped_palette() -> Dictionary:
	var data: Dictionary = load_record()
	var sid: String = String(data.get("equipped_skin", "classic"))
	if SKINS.has(sid):
		return SKINS[sid]
	return SKINS["classic"]


static func record_clear(time_sec: float, stars: int, coins: int, rank: String, is_hard: bool = false) -> Dictionary:
	var data: Dictionary = load_record()
	var is_new_record: bool = false
	var new_achs: Array[String] = []

	if is_hard:
		data["hard_clears"] = int(data["hard_clears"]) + 1
		if _try_grant_achievement(data, "hard_slayer"):
			new_achs.append("hard_slayer")
	else:
		data["clears"] = int(data["clears"]) + 1
		if _try_grant_achievement(data, "first_clear"):
			new_achs.append("first_clear")
		var prev_best_time: float = float(data["best_time_sec"])
		if prev_best_time <= 0.0 or time_sec < prev_best_time:
			data["best_time_sec"] = time_sec
			is_new_record = true
		if stars > int(data["best_stars"]):
			data["best_stars"] = stars
			is_new_record = true
		if coins > int(data["best_coins"]):
			data["best_coins"] = coins
		if _rank_score(rank) > _rank_score(String(data["best_rank"])):
			data["best_rank"] = rank
			is_new_record = true

	if stars >= 3 and _try_grant_achievement(data, "star_hunter"):
		new_achs.append("star_hunter")
	if rank == "S" and _try_grant_achievement(data, "rank_s"):
		new_achs.append("rank_s")

	# Hadiah bonus koin kemenangan!
	var bonus_coins: int = 40 if is_hard else 30
	data["wallet_coins"] = int(data["wallet_coins"]) + bonus_coins
	if int(data["wallet_coins"]) >= 100 and _try_grant_achievement(data, "rich_slime"):
		new_achs.append("rich_slime")

	save_record(data)
	return {"is_new_record": is_new_record, "new_achievements": new_achs, "bonus_coins": bonus_coins}


static func compute_rank(stars: int, total_stars: int, coins: int, time_sec: float, hp_left: int, is_hard: bool = false) -> String:
	var pts: int = 0
	if is_hard:
		if hp_left >= 4:
			pts += 4
		elif hp_left >= 2:
			pts += 3
		else:
			pts += 2
		if time_sec <= 65.0:
			pts += 3
		elif time_sec <= 105.0:
			pts += 2
		else:
			pts += 1
		if pts >= 6:
			return "S"
		if pts >= 4:
			return "A"
		return "B"

	if total_stars > 0 and stars >= total_stars:
		pts += 4
	elif stars >= 2:
		pts += 3
	elif stars >= 1:
		pts += 1

	if coins >= 140:
		pts += 2
	elif coins >= 70:
		pts += 1

	if time_sec <= 180.0:
		pts += 2
	elif time_sec <= 280.0:
		pts += 1

	if hp_left >= 4:
		pts += 1

	if pts >= 7:
		return "S"
	if pts >= 4:
		return "A"
	return "B"


static func format_time(sec: float) -> String:
	var total_sec: float = maxf(0.0, sec)
	var mins: int = int(total_sec / 60.0)
	var secs: float = fmod(total_sec, 60.0)
	return "%02d:%04.1f" % [mins, secs]


static func _rank_score(rank: String) -> int:
	match rank:
		"S":
			return 3
		"A":
			return 2
		"B":
			return 1
		_:
			return 0
