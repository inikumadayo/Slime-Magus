extends Control
class_name MinimapWidget

## Minimap Radar 2D Real-Time bergaya Guardian Tales — Scene-Aware untuk semua map playable!
## Menggambar denah akurat + posisi live Pip, NPC, Portal, Pintu/Segel, Jembatan, Musuh, Boss, Star Pieces, & Peti.

var player: Player = null
var _pulse: float = 0.0

# Skala piksel per meter dunia
const MAP_SCALE: float = 2.35
const HEADER_HEIGHT: float = 18.0

# Denah ruangan dunia: [x_min, x_max, z_min, z_max, warna_isi, warna_garis]
const DUNGEON_01_RECTS: Array = [
	[-10.0, 10.0, 10.0, 34.0, Color(0.20, 0.24, 0.18, 0.82), Color(0.55, 0.65, 0.45, 0.8)],   # Zona 0: Desa Prolog
	[-10.0, 10.0, -14.0, 10.0, Color(0.16, 0.20, 0.30, 0.85), Color(0.45, 0.68, 0.92, 0.85)], # Zona 1: Gerbang Angin
	[-3.2, 3.2, -18.0, -14.0, Color(0.14, 0.17, 0.26, 0.85), Color(0.45, 0.62, 0.82, 0.7)],   # Lorong 1->2
	[-14.0, 14.0, -42.0, -18.0, Color(0.22, 0.16, 0.30, 0.85), Color(0.72, 0.46, 0.95, 0.85)],# Zona 2: Kripta Api
	[-3.2, 3.2, -46.0, -42.0, Color(0.14, 0.17, 0.26, 0.85), Color(0.45, 0.62, 0.82, 0.7)],   # Lorong 2->3
	[-9.0, 9.0, -68.0, -46.0, Color(0.16, 0.24, 0.32, 0.85), Color(0.32, 0.84, 0.98, 0.85)],  # Zona 3: Lorong Pacu
	[-12.0, 12.0, -90.0, -68.0, Color(0.28, 0.16, 0.18, 0.85), Color(0.95, 0.42, 0.42, 0.85)],# Zona 4: Arena Penjaga
	[-3.8, 3.8, -95.2, -90.0, Color(0.26, 0.15, 0.22, 0.85), Color(0.92, 0.62, 0.35, 0.8)],   # Tangga 4->5
	[-12.0, 12.0, -117.2, -95.2, Color(0.32, 0.14, 0.26, 0.9), Color(1.0, 0.78, 0.28, 0.95)], # Zona 5: Altar Archmage
]

const VILLAGE_HUB_RECTS: Array = [
	[-16.9, 16.9, -16.9, 16.9, Color(0.20, 0.28, 0.20, 0.84), Color(0.62, 0.74, 0.46, 0.88)], # Alun-alun Eldergrove
	[-2.5, 2.5, -16.5, 16.5, Color(0.36, 0.31, 0.24, 0.78), Color(0.56, 0.48, 0.36, 0.55)],   # Jalan Utara-Selatan
	[-16.5, 16.5, -2.5, 2.5, Color(0.36, 0.31, 0.24, 0.78), Color(0.56, 0.48, 0.36, 0.55)],   # Jalan Barat-Timur
	[-14.5, -9.9, -5.8, -1.2, Color(0.46, 0.26, 0.18, 0.92), Color(0.86, 0.62, 0.36, 0.88)],  # Pondok Barat Laut
	[9.9, 14.5, -5.8, -1.2, Color(0.46, 0.26, 0.18, 0.92), Color(0.86, 0.62, 0.36, 0.88)],    # Pondok Timur Laut
	[-14.5, -9.9, 6.2, 10.8, Color(0.46, 0.26, 0.18, 0.92), Color(0.86, 0.62, 0.36, 0.88)],   # Pondok Barat Daya
	[9.9, 14.5, 6.2, 10.8, Color(0.46, 0.26, 0.18, 0.92), Color(0.86, 0.62, 0.36, 0.88)],     # Pondok Timur Daya
]

const DUNGEON_02_RECTS: Array = [
	[-11.5, 11.5, -2.0, 16.5, Color(0.14, 0.26, 0.26, 0.86), Color(0.38, 0.78, 0.72, 0.85)],  # Zona 1: Hutan Kabut
	[-13.5, 13.5, -12.0, -2.0, Color(0.08, 0.22, 0.42, 0.90), Color(0.32, 0.70, 0.95, 0.85)], # Sungai Ngarai
	[-11.5, 11.5, -36.0, -12.0, Color(0.12, 0.22, 0.25, 0.86), Color(0.36, 0.76, 0.78, 0.85)],# Zona 2: Pelataran Cermin
	[-4.8, 4.8, -50.2, -36.0, Color(0.20, 0.23, 0.26, 0.88), Color(0.62, 0.70, 0.74, 0.85)],  # Zona 3: Jembatan Ngarai
	[-12.2, 12.2, -76.2, -50.2, Color(0.26, 0.14, 0.20, 0.90), Color(0.95, 0.45, 0.42, 0.92)],# Zona 4: Arena Dread Knight
]

const DUNGEON_03_RECTS: Array = [
	[-11.2, 11.2, -12.0, 16.5, Color(0.14, 0.20, 0.36, 0.86), Color(0.52, 0.78, 0.98, 0.86)], # Zona 1: Aula Es
	[-9.0, 9.0, -10.0, 8.0, Color(0.28, 0.56, 0.78, 0.58), Color(0.68, 0.94, 1.0, 0.85)],     # Lantai Es Licin
	[-11.2, 11.2, -36.0, -12.0, Color(0.16, 0.18, 0.38, 0.86), Color(0.58, 0.66, 0.98, 0.86)],# Zona 2: Pelataran Penjaga Beku
	[-4.8, 4.8, -52.0, -36.0, Color(0.22, 0.17, 0.40, 0.88), Color(0.72, 0.56, 1.0, 0.86)],   # Zona 3: Tangga Singgasana
	[-12.5, 12.5, -78.2, -52.0, Color(0.28, 0.12, 0.34, 0.92), Color(0.92, 0.52, 1.0, 0.95)], # Zona 4: Singgasana Malakor
]

const PLAYGROUND_RECTS: Array = [
	[-16.0, 16.0, -16.0, 16.0, Color(0.18, 0.22, 0.30, 0.86), Color(0.58, 0.72, 0.90, 0.88)], # Arena Latihan
]


func _ready() -> void:
	clip_contents = true


func _process(delta: float) -> void:
	_pulse += delta * 4.5
	queue_redraw()


func _world_to_map(wpos: Vector3, center_world: Vector3) -> Vector2:
	var half := size * 0.5 + Vector2(0.0, HEADER_HEIGHT * 0.35)
	var dx: float = (wpos.x - center_world.x) * MAP_SCALE
	var dz: float = (wpos.z - center_world.z) * MAP_SCALE
	return half + Vector2(dx, dz)


func _get_room_rects(scene_name: String) -> Array:
	match scene_name:
		"VillageHub":
			return VILLAGE_HUB_RECTS
		"Dungeon_01":
			return DUNGEON_01_RECTS
		"Dungeon_02":
			return DUNGEON_02_RECTS
		"Dungeon_03":
			return DUNGEON_03_RECTS
		"GreyboxPlayground":
			return PLAYGROUND_RECTS
		_:
			return PLAYGROUND_RECTS


func _get_map_title(scene_name: String) -> String:
	match scene_name:
		"VillageHub":
			return "ELDERGROVE"
		"Dungeon_01":
			return "STAGE 1-1"
		"Dungeon_02":
			return "STAGE 1-2"
		"Dungeon_03":
			return "STAGE 1-3"
		"GreyboxPlayground":
			return "LATIHAN"
		_:
			return "RADAR"


func _draw_dashed_line(p1: Vector2, p2: Vector2, col: Color, width: float = 1.5, dash: float = 5.0, gap: float = 4.0) -> void:
	var total := p1.distance_to(p2)
	if total < 0.01:
		return
	var dir := (p2 - p1) / total
	var dist: float = 0.0
	while dist < total:
		var seg_end := minf(dist + dash, total)
		draw_line(p1 + dir * dist, p1 + dir * seg_end, col, width)
		dist += dash + gap


func _draw_rect_map(x_min: float, x_max: float, z_min: float, z_max: float, center_w: Vector3, fill_col: Color, border_col: Color, border_w: float = 1.5) -> void:
	var tl: Vector2 = _world_to_map(Vector3(x_min, 0.0, z_min), center_w)
	var br: Vector2 = _world_to_map(Vector3(x_max, 0.0, z_max), center_w)
	var rect := Rect2(tl, br - tl)
	draw_rect(rect, fill_col, true)
	draw_rect(rect, border_col, false, border_w)


func _draw_scene_landmarks(scene_root: Node, scene_name: String, center_w: Vector3) -> void:
	match scene_name:
		"VillageHub":
			# Air Mancur Kristal di pusat alun-alun (0, 0, 2.0)
			var fp := _world_to_map(Vector3(0.0, 0.0, 2.0), center_w)
			var fr: float = 5.2 + sin(_pulse * 0.9) * 0.8
			draw_circle(fp, fr, Color(0.22, 0.78, 0.98, 0.88))
			draw_arc(fp, fr + 1.0, 0.0, TAU, 16, Color(0.75, 0.96, 1.0, 0.92), 1.3)

			var hub_builder := scene_root.get_node_or_null("VillageHubBuilder")
			if hub_builder:
				# NPC Master Glim
				var glim := hub_builder.get_node_or_null("MasterGlim_Hub")
				if is_instance_valid(glim) and glim is Node3D:
					var np := _world_to_map((glim as Node3D).global_position, center_w)
					draw_circle(np, 4.2, Color(0.45, 0.78, 1.0, 0.96))

				# Toko Barnaby (emas-oranye dengan ring putih)
				var shop := hub_builder.get_node_or_null("BarnabyShopNPC")
				if is_instance_valid(shop) and shop is Node3D:
					var sp := _world_to_map((shop as Node3D).global_position, center_w)
					draw_circle(sp, 4.6, Color(1.0, 0.74, 0.22, 0.98))
					draw_arc(sp, 5.2, 0.0, TAU, 14, Color(1.0, 1.0, 1.0, 0.92), 1.2)

				# Papan Misi & Trofi (kotak cyan)
				var board := hub_builder.get_node_or_null("VillageQuestBoard")
				if is_instance_valid(board) and board is Node3D:
					var bp := _world_to_map((board as Node3D).global_position, center_w)
					draw_rect(Rect2(bp - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color(0.28, 0.94, 0.98, 0.95), true)
					draw_rect(Rect2(bp - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color(1.0, 1.0, 1.0, 0.85), false, 1.0)

				# 3 Portal Dunia (cincin berwarna jika terbuka, titik abu + X merah jika terkunci)
				for pname in ["Portal_Stage1_1", "Portal_Stage1_2", "Portal_Stage1_3"]:
					var pnode := hub_builder.get_node_or_null(pname)
					if is_instance_valid(pnode) and pnode is WorldPortal:
						var portal := pnode as WorldPortal
						var pp := _world_to_map(portal.global_position, center_w)
						if portal.is_unlocked:
							var pr: float = 5.0 + sin(_pulse * 1.1) * 0.7
							draw_circle(pp, pr * 0.55, Color(portal.portal_color.r, portal.portal_color.g, portal.portal_color.b, 0.55))
							draw_arc(pp, pr, 0.0, TAU, 16, portal.portal_color, 1.9)
						else:
							draw_circle(pp, 4.4, Color(0.22, 0.22, 0.26, 0.92))
							draw_arc(pp, 4.6, 0.0, TAU, 12, Color(0.65, 0.25, 0.28, 0.9), 1.2)
							draw_line(pp + Vector2(-3.0, -3.0), pp + Vector2(3.0, 3.0), Color(1.0, 0.28, 0.30, 0.95), 1.6)
							draw_line(pp + Vector2(-3.0, 3.0), pp + Vector2(3.0, -3.0), Color(1.0, 0.28, 0.30, 0.95), 1.6)

		"Dungeon_01":
			# Pintu-pintu Dungeon
			var shell := scene_root.get_node_or_null("DungeonShell")
			if shell:
				for child in shell.get_children():
					if is_instance_valid(child) and child is SlidingDoor:
						var door := child as SlidingDoor
						var dp := _world_to_map(door.global_position, center_w)
						var dcol := Color(0.32, 0.95, 0.45, 0.95) if door._is_open else Color(1.0, 0.34, 0.34, 0.95)
						draw_line(dp + Vector2(-7.0, 0.0), dp + Vector2(7.0, 0.0), dcol, 3.0)

			# NPC Master Glim
			var npc := scene_root.get_node_or_null("Zone0_PrologueVillage/MasterGlim")
			if is_instance_valid(npc) and npc is Node3D:
				var np := _world_to_map((npc as Node3D).global_position, center_w)
				draw_circle(np, 4.2, Color(0.45, 0.78, 1.0, 0.95))

			# Peti Harta Emas
			var chest := scene_root.get_node_or_null("Zone5_BossAltar/TreasureChest")
			if is_instance_valid(chest) and chest is Node3D:
				var cp := _world_to_map((chest as Node3D).global_position, center_w)
				draw_rect(Rect2(cp - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(1.0, 0.85, 0.25, 0.98), true)

		"Dungeon_02":
			var d2_builder := scene_root.get_node_or_null("Dungeon02Builder")
			var bridge_active := false
			if d2_builder:
				var mill := d2_builder.get_node_or_null("Windmill_Z1")
				if is_instance_valid(mill) and mill is WindWindmill:
					bridge_active = (mill as WindWindmill).is_activated

			# Jembatan Ngarai dinamis [-3.3, 3.3, -12.0, -2.0]
			if bridge_active:
				_draw_rect_map(-3.3, 3.3, -12.0, -2.0, center_w, Color(0.62, 0.44, 0.22, 0.94), Color(0.95, 0.80, 0.42, 0.95), 1.5)
			else:
				var btl := _world_to_map(Vector3(-3.3, 0.0, -12.0), center_w)
				var bbr := _world_to_map(Vector3(3.3, 0.0, -2.0), center_w)
				var btr := Vector2(bbr.x, btl.y)
				var bbl := Vector2(btl.x, bbr.y)
				var dim_col := Color(0.55, 0.62, 0.72, 0.55)
				_draw_dashed_line(btl, btr, dim_col, 1.4, 4.0, 3.0)
				_draw_dashed_line(btr, bbr, dim_col, 1.4, 4.0, 3.0)
				_draw_dashed_line(bbr, bbl, dim_col, 1.4, 4.0, 3.0)
				_draw_dashed_line(bbl, btl, dim_col, 1.4, 4.0, 3.0)
				# Penghalang sungai merah sebelum kincir diaktifkan
				var rbl := _world_to_map(Vector3(-3.4, 0.0, -1.75), center_w)
				var rbr := _world_to_map(Vector3(3.4, 0.0, -1.75), center_w)
				draw_line(rbl, rbr, Color(1.0, 0.34, 0.34, 0.95), 2.8)

			if d2_builder:
				# Kincir Angin Wisp
				var wmill := d2_builder.get_node_or_null("Windmill_Z1")
				if is_instance_valid(wmill) and wmill is Node3D:
					var mp := _world_to_map((wmill as Node3D).global_position, center_w)
					var wcol := Color(0.32, 0.95, 0.48, 0.98) if bridge_active else Color(0.28, 0.94, 1.0, 0.98)
					draw_circle(mp, 4.2, wcol)
					draw_arc(mp, 5.2, 0.0, TAU, 12, Color(1.0, 1.0, 1.0, 0.85), 1.1)

				# Cermin A & B
				for mname in ["Mirror_A", "Mirror_B"]:
					var mnode := d2_builder.get_node_or_null(mname)
					if is_instance_valid(mnode) and mnode is Node3D:
						var mpt := _world_to_map((mnode as Node3D).global_position, center_w)
						draw_rect(Rect2(mpt - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(0.38, 0.96, 1.0, 0.95), true)

				# Reseptor Kristal di (6.0, 0.0, -33.2)
				var recp := _world_to_map(Vector3(6.0, 0.0, -33.2), center_w)
				draw_circle(recp, 3.3, Color(0.55, 0.88, 1.0, 0.92))

				# Gerbang Segel Zona 2 di (0.0, 0.0, -36.0)
				var gate_open := bool(d2_builder.get("_gate_z2_open"))
				var gp := _world_to_map(Vector3(0.0, 0.0, -36.0), center_w)
				var gcol := Color(0.32, 0.95, 0.45, 0.95) if gate_open else Color(1.0, 0.34, 0.34, 0.95)
				draw_line(gp + Vector2(-8.0, 0.0), gp + Vector2(8.0, 0.0), gcol, 3.0)

				# Peti Harta Stage 1-2
				var chest2 := d2_builder.get_node_or_null("TreasureChest_Stage2")
				if is_instance_valid(chest2) and chest2 is Node3D:
					var cp2 := _world_to_map((chest2 as Node3D).global_position, center_w)
					draw_rect(Rect2(cp2 - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(1.0, 0.85, 0.25, 0.98), true)

		"Dungeon_03":
			var d3_builder := scene_root.get_node_or_null("Dungeon03Builder")
			if d3_builder:
				# Segel Beku Zona 2 (hilang setelah 5 musuh kalah)
				var seal := d3_builder.get_node_or_null("FrostSealBarrier_Z2")
				if is_instance_valid(seal) and seal is Node3D:
					var sp := _world_to_map((seal as Node3D).global_position, center_w)
					draw_line(sp + Vector2(-7.5, 0.0), sp + Vector2(7.5, 0.0), Color(0.86, 0.30, 0.98, 0.96), 3.0)

				# Dinding Es Retak (bisa dihancurkan pakai Stone Slam [2])
				var ice_gate := d3_builder.get_node_or_null("BreakableIceGate")
				if is_instance_valid(ice_gate) and ice_gate is Node3D:
					var ip := _world_to_map((ice_gate as Node3D).global_position, center_w)
					draw_line(ip + Vector2(-6.5, 0.0), ip + Vector2(6.5, 0.0), Color(1.0, 0.62, 0.26, 0.96), 3.0)

				# Peti Kristal Agung Stage 1-3
				var chest3 := d3_builder.get_node_or_null("GrandCrystalChest")
				if is_instance_valid(chest3) and chest3 is Node3D:
					var cp3 := _world_to_map((chest3 as Node3D).global_position, center_w)
					draw_rect(Rect2(cp3 - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(1.0, 0.82, 0.35, 0.98), true)
					draw_rect(Rect2(cp3 - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(0.82, 0.45, 1.0, 0.96), false, 1.4)

		"GreyboxPlayground":
			_draw_playground_doors(scene_root, center_w)


func _draw_playground_doors(node: Node, center_w: Vector3) -> void:
	for child in node.get_children():
		if is_instance_valid(child):
			if child is SlidingDoor:
				var door := child as SlidingDoor
				var dp := _world_to_map(door.global_position, center_w)
				var dcol := Color(0.32, 0.95, 0.45, 0.95) if door._is_open else Color(1.0, 0.34, 0.34, 0.95)
				draw_line(dp + Vector2(-7.0, 0.0), dp + Vector2(7.0, 0.0), dcol, 3.0)
			if child.get_child_count() > 0:
				_draw_playground_doors(child, center_w)


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return

	var center_w: Vector3 = player.global_position
	var scene_root := get_tree().current_scene
	var scene_name: String = scene_root.name if scene_root != null else ""

	# Latar belakang radar gelap
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.11, 0.86), true)

	# Grid halus
	var step_px: float = 16.0
	var ox: float = fposmod(-center_w.x * MAP_SCALE, step_px)
	var oz: float = fposmod(-center_w.z * MAP_SCALE, step_px)
	var gx: float = ox
	while gx < size.x:
		draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), Color(1.0, 1.0, 1.0, 0.04), 1.0)
		gx += step_px
	var gz: float = oz
	while gz < size.y:
		draw_line(Vector2(0.0, gz), Vector2(size.x, gz), Color(1.0, 1.0, 1.0, 0.04), 1.0)
		gz += step_px

	# Gambar denah ruangan sesuai scene aktif
	for r in _get_room_rects(scene_name):
		_draw_rect_map(float(r[0]), float(r[1]), float(r[2]), float(r[3]), center_w, r[4] as Color, r[5] as Color, 1.5)

	# Gambar landmark spesifik scene
	if scene_root:
		_draw_scene_landmarks(scene_root, scene_name, center_w)

	# Star Pieces (bintang emas berdenyut)
	for s_node in get_tree().get_nodes_in_group("star_pieces"):
		if is_instance_valid(s_node) and s_node is Node3D and (s_node as Node3D).visible:
			var sp := _world_to_map((s_node as Node3D).global_position, center_w)
			var sr: float = 3.2 + sin(_pulse) * 0.9
			draw_circle(sp, sr, Color(1.0, 0.9, 0.28, 0.95))

	# Musuh & Ketiga Boss (BossCore, IronDreadKnight, LordMalakor)
	for t_node in get_tree().get_nodes_in_group("magic_targets"):
		if not is_instance_valid(t_node) or not (t_node is Node3D):
			continue
		var tp := _world_to_map((t_node as Node3D).global_position, center_w)
		if t_node is BossCore or t_node is IronDreadKnight or t_node is LordMalakor:
			var br_size: float = 5.5 + sin(_pulse * 1.4) * 1.2
			draw_circle(tp, br_size, Color(1.0, 0.22, 0.42, 0.96))
			draw_circle(tp, br_size * 0.45, Color(1.0, 0.88, 0.45, 1.0))
		else:
			draw_circle(tp, 3.4, Color(1.0, 0.36, 0.32, 0.92))

	# Panah Pip di pusat radar mengikuti arah hadap
	var c := size * 0.5 + Vector2(0.0, HEADER_HEIGHT * 0.35)
	var fdir: Vector2 = Vector2(player.facing_dir.x, player.facing_dir.z)
	if fdir.length() < 0.05:
		fdir = Vector2(0.0, -1.0)
	else:
		fdir = fdir.normalized()
	var perp := Vector2(-fdir.y, fdir.x)
	var tri := PackedVector2Array([
		c + fdir * 7.5,
		c - fdir * 5.0 + perp * 4.8,
		c - fdir * 5.0 - perp * 4.8,
	])
	draw_colored_polygon(tri, Color(0.28, 0.96, 0.95, 1.0))
	draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(1.0, 1.0, 1.0, 0.95), 1.4)

	# Pita header tipis dengan nama map singkat & kompas 'U' (Utara) di sudut kanan atas
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, HEADER_HEIGHT)), Color(0.06, 0.07, 0.14, 0.92), true)
	draw_line(Vector2(0.0, HEADER_HEIGHT), Vector2(size.x, HEADER_HEIGHT), Color(0.92, 0.76, 0.32, 0.55), 1.0)
	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(7.0, 13.0), _get_map_title(scene_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.96, 0.90, 0.68, 0.96))
		draw_string(font, Vector2(size.x - 16.0, 13.0), "U", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.45, 0.94, 1.0, 0.98))

	# Bingkai emas radar
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.92, 0.76, 0.32, 0.78), false, 2.0)
