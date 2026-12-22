extends Node
class_name KayKitSkeletonAnimator

## Pengatur Animasi Skeletal Asli untuk KayKit Skeletons (Rig_Medium) di Godot 4.
## - Memuat animasi dari Rig_Medium_*.glb sekali saja (cached) & memetakan track tulang otomatis.
## - Memasang senjata/perisai langsung ke BoneAttachment3D (handslot.r / handslot.l) agar ikut bergerak!
## - Mendukung transisi cross-fade mulus (0.15s) dan animasi one-shot + kembali ke loop otomatis.

const ANIM_PACKS: Array[String] = [
	"res://assets/models/kaykit_skeletons/animations/Rig_Medium_General.glb",
	"res://assets/models/kaykit_skeletons/animations/Rig_Medium_MovementBasic.glb",
	"res://assets/models/kaykit_skeletons/animations/Rig_Medium_CombatMelee.glb",
	"res://assets/models/kaykit_skeletons/animations/Rig_Medium_CombatRanged.glb",
]

const LOOP_ANIMS: Array[String] = [
	"Idle_A",
	"Idle_B",
	"Walking_A",
	"Walking_B",
	"Running_A",
	"Running_B",
	"Melee_Blocking",
	"Ranged_Magic_Spellcasting",
	"Ranged_Magic_Spellcasting_Long",
	"Ranged_Bow_Aiming_Idle",
]

static var _raw_anim_cache: Dictionary = {} # anim_name -> Animation (unremapped)
static var _cache_loaded: bool = false

var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _current_anim: String = ""
var _one_shot_timer: float = 0.0
var _fallback_loop: String = "Idle_A"


func setup_for_model(model_root: Node3D) -> bool:
	if model_root == null:
		return false

	_skeleton = _find_skeleton(model_root)
	if _skeleton == null:
		return false

	_ensure_cache_loaded()

	_anim_player = AnimationPlayer.new()
	_anim_player.name = "KayKitAnimPlayer"
	model_root.add_child(_anim_player)

	var target_skel_path := String(model_root.get_path_to(_skeleton))
	var lib := AnimationLibrary.new()

	for anim_name in _raw_anim_cache.keys():
		var src_anim := _raw_anim_cache[anim_name] as Animation
		if src_anim == null:
			continue
		var remapped := _remap_animation_for_skeleton(src_anim, target_skel_path, String(anim_name))
		lib.add_animation(StringName(anim_name), remapped)

	_anim_player.add_animation_library(&"", lib)
	return true


func attach_to_hand(weapon_scene_path: String, hand_bone: String = "handslot.r", local_pos: Vector3 = Vector3.ZERO, local_rot_deg: Vector3 = Vector3.ZERO, local_scale: Vector3 = Vector3.ONE) -> Node3D:
	if _skeleton == null or not ResourceLoader.exists(weapon_scene_path):
		return null
	var bone_idx: int = _skeleton.find_bone(hand_bone)
	if bone_idx < 0:
		# Fallback ke hand.r / hand.l jika handslot tidak ditemukan
		var fallback_bone := "hand.r" if hand_bone.ends_with(".r") else "hand.l"
		bone_idx = _skeleton.find_bone(fallback_bone)
		if bone_idx < 0:
			return null
		hand_bone = fallback_bone

	var attachment := BoneAttachment3D.new()
	attachment.name = "Attach_" + hand_bone.replace(".", "_")
	attachment.bone_name = hand_bone
	_skeleton.add_child(attachment)

	var scene := load(weapon_scene_path) as PackedScene
	if scene == null:
		return null
	var weapon := scene.instantiate() as Node3D
	if weapon == null:
		return null
	weapon.position = local_pos
	weapon.rotation_degrees = local_rot_deg
	weapon.scale = local_scale
	attachment.add_child(weapon)
	return weapon


func attach_node_to_hand(node: Node3D, hand_bone: String = "handslot.l") -> Node3D:
	if _skeleton == null or node == null:
		return null
	var bone_idx: int = _skeleton.find_bone(hand_bone)
	if bone_idx < 0:
		var fallback_bone := "hand.r" if hand_bone.ends_with(".r") else "hand.l"
		bone_idx = _skeleton.find_bone(fallback_bone)
		if bone_idx < 0:
			return null
		hand_bone = fallback_bone
	var attachment := BoneAttachment3D.new()
	attachment.name = "AttachNode_" + hand_bone.replace(".", "_")
	attachment.bone_name = hand_bone
	_skeleton.add_child(attachment)
	attachment.add_child(node)
	return node


func play_loop(anim_name: String, speed: float = 1.0, blend: float = 0.16) -> void:
	_fallback_loop = anim_name
	if _one_shot_timer > 0.0:
		return
	_play_internal(anim_name, speed, blend, false)


func play_one_shot(anim_name: String, speed: float = 1.0, blend: float = 0.08, lock_duration: float = -1.0) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	var anim_len: float = _anim_player.get_animation(anim_name).length / maxf(0.1, speed)
	_one_shot_timer = lock_duration if lock_duration >= 0.0 else anim_len
	_play_internal(anim_name, speed, blend, true)


func play_death(anim_name: String = "Death_A", speed: float = 1.15) -> void:
	_one_shot_timer = 99.0 # Kunci di pose mati
	_play_internal(anim_name, speed, 0.08, true)


func _process(delta: float) -> void:
	if _one_shot_timer > 0.0 and _one_shot_timer < 50.0:
		_one_shot_timer -= delta
		if _one_shot_timer <= 0.0:
			_one_shot_timer = 0.0
			_play_internal(_fallback_loop, 1.0, 0.18, false)


func _play_internal(anim_name: String, speed: float, blend: float, force_restart: bool) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	if not force_restart and _current_anim == anim_name and _anim_player.is_playing():
		_anim_player.speed_scale = speed
		return
	_current_anim = anim_name
	_anim_player.play(anim_name, blend, speed)


static func _ensure_cache_loaded() -> void:
	if _cache_loaded:
		return
	_cache_loaded = true

	var wanted: Array[String] = [
		"Idle_A", "Idle_B", "Hit_A", "Hit_B", "Death_A", "Death_B", "Spawn_Ground",
		"Walking_A", "Running_A", "Running_B",
		"Melee_1H_Attack_Slice_Diagonal", "Melee_1H_Attack_Chop", "Melee_Blocking", "Melee_Block_Attack", "Melee_Block_Hit",
		"Ranged_Magic_Raise", "Ranged_Magic_Shoot", "Ranged_Magic_Spellcasting", "Ranged_Magic_Summon",
	]

	for pack_path in ANIM_PACKS:
		if not ResourceLoader.exists(pack_path):
			continue
		var pack_scene := load(pack_path) as PackedScene
		if pack_scene == null:
			continue
		var inst := pack_scene.instantiate()
		var ap := _find_anim_player(inst)
		if ap != null:
			for anim_name in ap.get_animation_list():
				if wanted.has(anim_name) and not _raw_anim_cache.has(anim_name):
					var anim := ap.get_animation(anim_name)
					if anim != null:
						_raw_anim_cache[anim_name] = anim.duplicate(true)
		inst.free()


func _remap_animation_for_skeleton(src: Animation, target_skel_path: String, anim_name: String) -> Animation:
	var anim := src.duplicate(true) as Animation
	anim.loop_mode = Animation.LOOP_LINEAR if LOOP_ANIMS.has(anim_name) else Animation.LOOP_NONE
	for t_idx in range(anim.get_track_count()):
		var old_path := String(anim.track_get_path(t_idx))
		var colon_pos: int = old_path.find(":")
		if colon_pos >= 0:
			var subprop := old_path.substr(colon_pos + 1)
			anim.track_set_path(t_idx, NodePath(target_skel_path + ":" + subprop))
	return anim


static func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


static func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_anim_player(child)
		if found != null:
			return found
	return null
