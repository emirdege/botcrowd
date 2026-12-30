extends RefCounted
## Opens what was delivered and measures it against its brief. Used by briefs.gd.

const Alone := preload("alone.gd")
const POSES := 6           # pictures of each clip
const STEPS := 60          # how many moments of a clip are looked at
const UNSEEN := "[-_$](colonly|convcolonly|navmesh|occonly|noimp)\\d*$"   # Godot makes no picture of these
const SOUND_PEAK := -1.0   # dB. Louder can distort when several sounds meet

var root: Window
var numbers: Dictionary
var scenes := {}           # path -> {scene, state}

func _init(root_: Window, numbers_: Dictionary) -> void:
	root = root_
	numbers = numbers_

func _bad(item: Dictionary, text: String) -> void:
	note(item, "problem", text)

func _note(item: Dictionary, text: String) -> void:
	note(item, "note", text)

func check(item: Dictionary, owner_: Dictionary) -> void:
	var path := str(item.spec.get("file", owner_.spec.get("file", "") if item.kind == "animation" else ""))
	if path == "" or item.kind in ["map", "screen"]:
		return
	if item.kind == "sound":
		_sounds(item, path)
		return
	if not FileAccess.file_exists(path):
		return
	match path.get_extension().to_lower():
		"glb", "gltf": await _model(item, owner_, path)
		"png", "webp", "jpg": _picture(item, owner_, path)
		"tscn", "scn", "gdshader": item.measured.here = true
		_: _note(item, "%s is a kind of file that is not measured. Use .glb for models, .png for pictures" % path.get_file())

static func note(item: Dictionary, level: String, text: String) -> void:
	item.found.append([level, text])

static func num(data: Dictionary, key: String, fallback := 0.0) -> float:
	var value: Variant = data.get(key, fallback)
	return float(value) if value is float or value is int else fallback

static func of(data: Dictionary, key: String) -> Dictionary:
	return data[key] if data.get(key) is Dictionary else {}

static func list(data: Dictionary, key: String) -> Array:
	return data[key] if data.get(key) is Array else []

# ---- 3D ----

func _open(path: String) -> Dictionary:
	if not scenes.has(path):
		var state := GLTFState.new()
		var document := GLTFDocument.new()
		if document.append_from_file(ProjectSettings.globalize_path(path), state) != OK:
			return {}
		var scene := document.generate_scene(state)
		if scene == null:
			return {}
		root.add_child(scene)
		scenes[path] = {"scene": scene, "state": state}
	return scenes[path]

func _model(item: Dictionary, owner_: Dictionary, path: String) -> void:
	var spec: Dictionary = item.spec
	var opened := _open(path)
	if opened.is_empty():
		_bad(item, "%s cannot be opened" % path.get_file())
		return
	var scene: Node = opened.scene
	item.measured.here = true
	if item.kind != "animation":
		_shape(item, scene, opened.state)
	if not list(spec, "clips").is_empty():
		await _motion(item, owner_, scene)

func _shape(item: Dictionary, scene: Node, state: GLTFState) -> void:
	var spec: Dictionary = item.spec
	var hidden := RegEx.create_from_string("(?i)" + UNSEEN)
	var box := AABB()
	var first := true
	var triangles := 0
	var surfaces := 0
	var materials := {}
	var collision := false
	var names := {}
	for node: Node in [scene] + scene.find_children("*", "", true, false):
		names[str(node.name).to_lower()] = true
		collision = collision or "col" in str(node.name).to_lower().get_slice("-", str(node.name).get_slice_count("-") - 1) and "-" in str(node.name)
		if node is Node3D and not node.transform.basis.get_scale().is_equal_approx(Vector3.ONE):
			_note(item, "%s has a scale of its own (%.2f). Apply the scale in Blender, or shapes and bones added in Godot will be off" % [node.name, node.transform.basis.get_scale().x])
		if not node is MeshInstance3D or hidden.search(str(node.name)):
			continue
		var mesh: Mesh = node.mesh
		var here: AABB = node.global_transform * mesh.get_aabb()
		box = here if first else box.merge(here)
		first = false
		for i in mesh.get_surface_count():
			surfaces += 1
			var arrays := mesh.surface_get_arrays(i)
			var index: Variant = arrays[Mesh.ARRAY_INDEX]
			triangles += (index.size() if index else arrays[Mesh.ARRAY_VERTEX].size()) / 3
			if mesh.surface_get_material(i):
				materials[mesh.surface_get_material(i)] = true
	if first:
		_bad(item, "there is no visible mesh in the file")
		return
	var texture := 0
	for image: Texture2D in state.get_images():
		if image:
			texture = maxi(texture, maxi(image.get_width(), image.get_height()))
	var bones := 0
	for skeleton: Skeleton3D in scene.find_children("*", "Skeleton3D", true, false):
		bones += skeleton.get_bone_count()
	item.measured.merge({"size": box.size.snappedf(0.01), "triangles": triangles, "materials": materials.size(), "largest texture": texture, "bones": bones})
	for pair: Array in [["triangles", triangles], ["materials", materials.size()], ["texture", texture], ["bones", bones]]:
		if spec.has(pair[0]) and pair[1] > num(spec, pair[0]):
			_bad(item, "%d %s, the brief allows %d" % [pair[1], "px in the largest texture" if pair[0] == "texture" else pair[0], spec[pair[0]]])
	if materials.is_empty():
		_note(item, "no material came along. Procedural Blender materials do not export: bake them, or use plain colours")
	if surfaces > materials.size() and materials.size() > 0:
		_note(item, "%d separate pieces are drawn with %d materials. Join what moves together, each piece costs a draw call" % [surfaces, materials.size()])
	if spec.has("parts"):
		for part: Variant in spec.parts:
			if not names.keys().any(func(n: String) -> bool: return n == str(part).to_lower() or n.begins_with(str(part).to_lower() + "-")):
				_bad(item, "the part %s is not in the file" % part)
		return   # the parts stand side by side, so size and origin say nothing
	if spec.has("height"):
		_compare(item, "high", box.size.y, num(spec, "height"), "m")
	var size := list(spec, "size")
	if size.size() == 3:
		for i in 3:
			_compare(item, ["wide (x)", "high (y)", "deep (z)"][i], box.size[i], size[i], "m")
	var large := maxf(box.size.y, 0.01)
	if spec.get("origin", "feet" if item.kind == "character" else "") in ["feet", "bottom"]:
		if absf(box.position.y) > large * 0.03:
			_bad(item, "the lowest point is at %.2f m instead of 0, so it would %s" % [box.position.y, "float" if box.position.y > 0 else "sink into the ground"])
		var middle := box.get_center()
		if absf(middle.x) > box.size.x * 0.25 or absf(middle.z) > maxf(box.size.z, box.size.x) * 0.35:
			_note(item, "it stands %.2f m sideways and %.2f m forward of its own origin" % [middle.x, middle.z])
	elif spec.get("origin", "") == "center" and box.get_center().length() > box.size.length() * 0.05:
		_bad(item, "the origin is %.2f m away from the centre" % box.get_center().length())
	if spec.get("collision", false) and not collision:
		_bad(item, "there is no collision shape. Add a simple mesh whose name ends in -colonly or -convcolonly")

func _compare(item: Dictionary, what: String, got: float, wanted: float, unit: String, tolerance := 0.05) -> void:
	if wanted <= 0 or absf(got - wanted) <= wanted * tolerance:
		return
	var hint := ""
	for factor: Array in [[100.0, "Centimetres instead of metres"], [0.01, "Metres were divided by 100"], [2.54, "Inches"], [39.37, "Inches"]]:
		if absf(got / wanted - factor[0]) < factor[0] * 0.06:
			hint = ". %s?" % factor[1]
	_bad(item, "%.2f %s %s, the brief says %.2f%s" % [got, unit, what, wanted, hint])

static func _loops(name_: String) -> bool:
	var low := name_.to_lower()
	return low.begins_with("loop") or low.ends_with("loop") or low.begins_with("cycle") or low.ends_with("cycle")

## Clips are compared without the "-loop" that tells Godot to repeat them.
static func plain(name_: String) -> String:
	return RegEx.create_from_string("(?i)([-_$ ]?(loop|cycle)$|^(loop|cycle)[-_$ ]?)").sub(name_, "").to_lower()

func _motion(item: Dictionary, owner_: Dictionary, scene: Node) -> void:
	var players := scene.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		_bad(item, "there is no animation in the file. Every action needs a name and has to be part of the export")
		return
	var player: AnimationPlayer = players[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var by_name := {}
	for name_ in player.get_animation_list():
		by_name[plain(str(name_).get_file())] = name_
	var skeletons := scene.find_children("*", "Skeleton3D", true, false)
	var wanted := {}
	for clip: Dictionary in item.spec.clips:
		wanted[plain(str(clip.get("name", "")))] = true
		if not by_name.has(plain(str(clip.get("name", "")))):
			_bad(item, "the clip %s is missing. In the file: %s" % [clip.get("name", ""), ", ".join(by_name.values())])
			continue
		var name_: StringName = by_name[plain(clip.name)]
		var length := player.get_animation(name_).length
		if absf(length - num(clip, "seconds")) > maxf(0.05, num(clip, "seconds") * 0.08):
			_bad(item, "%s takes %.2f s, the brief says %.2f" % [clip.name, length, clip.seconds])
		if clip.get("loop", false) and not _loops(name_):
			_bad(item, "%s has to repeat. Call it %s-loop in Blender, or it stops after one round" % [clip.name, clip.name])
		if skeletons.is_empty():
			continue
		await _pose(item, owner_, clip, player, name_, skeletons[0], length)
	for name_: String in by_name:
		if item.spec.has("file") and not wanted.has(name_) and name_ != "reset":
			_note(item, "the clip %s is in the file, but not in the brief" % by_name[name_])

func _pose(item: Dictionary, owner_: Dictionary, clip: Dictionary, player: AnimationPlayer, name_: StringName, skeleton: Skeleton3D, length: float) -> void:
	var height := num(owner_.spec, "height", 1.0)
	var bones := skeleton.get_bone_count()
	var path: Array = []        # moment -> places of all bones
	player.play(name_)
	for i in STEPS + 1:
		player.seek(length * i / STEPS, true)
		skeleton.force_update_all_bone_transforms()
		var now := PackedVector3Array()
		for b in bones:
			now.append(skeleton.global_transform * skeleton.get_bone_global_pose(b).origin)
		path.append(now)
	player.stop()
	var top := 0
	while top < bones - 1 and skeleton.get_bone_parent(top) != -1:
		top += 1
	var travel: Vector3 = path[STEPS][top] - path[0][top]
	travel.y = 0
	if clip.get("loop", false):
		var worst := 0.0
		var where := 0
		for b in bones:
			var jump: float = (path[STEPS][b] - path[0][b] - travel).length()
			if jump > worst:
				worst = jump
				where = b
		if worst > height * 0.02:
			_bad(item, "%s jumps by %.2f m at %s when it starts again. The last pose has to be the first one" % [clip.name, worst, skeleton.get_bone_name(where)])
	var moves := false
	for i in range(1, STEPS + 1):
		for b in bones:
			moves = moves or not path[i][b].is_equal_approx(path[0][b])
	if not moves:
		_bad(item, "nothing moves in " + clip.name)
	if num(clip, "speed") > 0 and moves:
		_feet(item, owner_, clip, skeleton, path, length, travel, height)
	var reach := of(clip, "reach")
	if not reach.is_empty():
		var bone := _bone(skeleton, str(reach.get("bone", "")))
		if bone < 0:
			_bad(item, "%s: there is no bone %s" % [clip.name, reach.get("bone", "")])
			return
		var far := 0
		for i in STEPS + 1:
			if path[i][bone].z > path[far][bone].z:
				far = i
		var at := length * far / STEPS
		item.measured["%s reaches" % clip.name] = "%.2f m at %.2f s" % [path[far][bone].z, at]
		if num(reach, "distance") > 0 and absf(path[far][bone].z - num(reach, "distance")) > num(reach, "distance") * 0.15:
			_bad(item, "%s: %s comes %.2f m forward, the brief says %.2f. The hit would not match the picture" % [clip.name, reach.bone, path[far][bone].z, reach.distance])
		if of(clip, "events").has("contact") and absf(at - num(clip.events, "contact")) > 0.07:
			_bad(item, "%s: %s is farthest forward at %.2f s, the hit counts at %.2f s" % [clip.name, reach.bone, at, clip.events.contact])

static func _bone(skeleton: Skeleton3D, name_: String) -> int:
	for b in skeleton.get_bone_count():
		if skeleton.get_bone_name(b).to_lower().replace(".", "_") == name_.to_lower().replace(".", "_"):
			return b
	return -1

## A foot on the ground has to move back exactly as fast as the game moves the body forward.
func _feet(item: Dictionary, owner_: Dictionary, clip: Dictionary, skeleton: Skeleton3D, path: Array, length: float, travel: Vector3, height: float) -> void:
	var feet: Array[int] = []
	var asked := list(item.spec, "feet") + list(owner_.spec, "feet")
	for b in skeleton.get_bone_count():
		var name_ := skeleton.get_bone_name(b).to_lower()
		if asked.is_empty() and ("foot" in name_ or "ankle" in name_) and not "ik" in name_ or not asked.is_empty() and asked.any(func(f: Variant) -> bool: return _bone(skeleton, str(f)) == b):
			feet.append(b)
	if feet.is_empty():
		_note(item, "%s: no bone is called foot, so sliding was not measured. Name them in \"feet\"" % clip.name)
		return
	var speeds: Array[float] = []
	for b in feet:
		var low := INF
		for now: PackedVector3Array in path:
			low = minf(low, now[b].y)
		for i in range(1, STEPS + 1):
			if path[i][b].y < low + height * 0.02 and path[i - 1][b].y < low + height * 0.02:
				speeds.append((path[i - 1][b].z - path[i][b].z) / (length / STEPS))
	if speeds.is_empty():
		_note(item, "%s: no foot stays on the ground long enough to measure" % clip.name)
		return
	speeds.sort()
	var own := travel.z / length
	var got: float = speeds[speeds.size() / 2] + own
	var wanted := num(clip, "speed")
	item.measured["%s, speed of the feet" % clip.name] = "%.2f m/s" % got
	if own > wanted * 0.3 and not clip.get("travels", false):
		_bad(item, "%s walks away from its origin by itself, and the game would move it a second time. Animate it on the spot, or write \"travels\": true and use root motion" % clip.name)
	elif got < -wanted * 0.3:
		_bad(item, "%s goes backwards: the model faces the wrong way. The face has to look along -Y in Blender, which is +Z in Godot" % clip.name)
	elif absf(got - wanted) > wanted * 0.2:
		_bad(item, "%s: the feet move at %.2f m/s, the game at %.2f. They would slide. %s" % [clip.name, got, wanted, "Change the stride, or play it %.2f times as fast" % (wanted / got) if got > wanted * 0.2 else "The stride is far too short"])

## A model from the front and the side, clips as rows of poses seen from the side.
func picture(item: Dictionary, owner_: Dictionary, out: String) -> void:
	var path := str(item.spec.get("file", owner_.spec.get("file", "") if item.kind == "animation" else ""))
	if not scenes.has(path):
		return
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 30, 0)
	light.light_energy = 0.7
	view.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#d9d6cf")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.45
	view.add_child(world)
	var scene: Node3D = scenes[path].scene
	var hidden := RegEx.create_from_string("(?i)" + UNSEEN)
	for skeleton: Skeleton3D in scene.find_children("*", "Skeleton3D", true, false):
		skeleton.reset_bone_poses()
	var box := AABB()
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		mesh.visible = hidden.search(str(mesh.name)) == null
		if mesh.visible:
			box = box.merge(mesh.global_transform * mesh.get_aabb()) if box.size != Vector3.ZERO else mesh.global_transform * mesh.get_aabb()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	scene.reparent(view)
	var wide := maxf(box.size.x, box.size.z)
	var sheet: Image
	if item.kind == "animation":
		view.size = Vector2i(240, 240)
		camera.size = maxf(box.size.y, wide) * 1.5
		var players := scene.find_children("*", "AnimationPlayer", true, false)
		var clips := list(item.spec, "clips")
		if players.is_empty() or clips.is_empty():
			view.queue_free()
			return
		sheet = Image.create(240 * POSES, 240 * clips.size(), false, Image.FORMAT_RGBA8)
		for c in clips.size():
			for name_: StringName in players[0].get_animation_list():
				if plain(str(name_)) == plain(str(clips[c].get("name", ""))):
					players[0].play(name_)
					for i in POSES:
						players[0].seek(players[0].current_animation_length * i / (POSES - (0 if clips[c].get("loop", false) else 1)), true)
						var one := await _shot(view, camera, box, PI / 2)
						sheet.blit_rect(one, Rect2i(0, 0, 240, 240), Vector2i(i, c) * 240)
					players[0].stop()
	else:
		view.size = Vector2i(440, 440)
		camera.size = maxf(box.size.y, wide) * 1.2
		sheet = Image.create(880, 440, false, Image.FORMAT_RGBA8)
		for i in 2:
			sheet.blit_rect(await _shot(view, camera, box, [0.0, PI / 2][i]), Rect2i(0, 0, 440, 440), Vector2i(i * 440, 0))
	var file: String = "brief_%s.png" % item.id
	sheet.save_png(out.path_join(file))
	item.pictures.append(file)
	scene.reparent(root)
	view.queue_free()

func _shot(view: SubViewport, camera: Camera3D, box: AABB, turn: float) -> Image:
	camera.rotation.y = -turn   # 0 sees the face, a quarter turn sees it walk to the right
	camera.position = box.get_center() + camera.basis.z * 50
	for i in 2:
		await root.get_tree().process_frame
	await Alone.drawn()
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image

# ---- 2D ----

func _picture(item: Dictionary, owner_: Dictionary, path: String) -> void:
	var spec: Dictionary = item.spec
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null or image.is_empty():
		_bad(item, "%s cannot be opened" % path.get_file())
		return
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	item.measured.here = true
	item.measured["picture"] = "%d x %d px" % [image.get_width(), image.get_height()]
	if num(spec, "texture") > 0 and maxi(image.get_width(), image.get_height()) > num(spec, "texture"):
		_bad(item, "the picture is %d px large, the brief allows %d" % [maxi(image.get_width(), image.get_height()), spec.texture])
	if image.detect_alpha() == Image.ALPHA_NONE:
		_bad(item, "the background is not transparent")
		return
	var scale := num(spec, "scale", num(owner_.spec, "scale", 1.0))
	var frame := list(spec, "frame") if spec.has("frame") else list(owner_.spec, "frame")
	if frame.size() != 2:
		var used := image.get_used_rect().size
		var size := list(spec, "size")
		if size.size() == 2:
			_compare(item, "wide", used.x / scale, size[0], "px")
			_compare(item, "high", used.y / scale, size[1], "px")
		return
	var cell := Vector2i(int(frame[0]), int(frame[1]))
	if image.get_width() % cell.x or image.get_height() % cell.y:
		_bad(item, "%d x %d px cannot be cut into frames of %d x %d" % [image.get_width(), image.get_height(), cell.x, cell.y])
		return
	var rows := image.get_height() / cell.y
	var columns := image.get_width() / cell.x
	var clips := list(spec, "clips")
	for c in clips.size():
		var clip: Dictionary = clips[c]
		var row := int(num(clip, "row", c))
		var count := int(num(clip, "frames"))
		if count <= 0:
			_note(item, "%s: the brief does not say how many frames" % clip.get("name", ""))
			continue
		if row >= rows or count > columns:
			_bad(item, "%s needs row %d with %d frames, the picture has %d rows of %d" % [clip.name, row, count, rows, columns])
			continue
		var feet: Array[int] = []
		for i in count:
			var used := image.get_region(Rect2i(Vector2i(i, row) * cell, cell)).get_used_rect()
			if used.size == Vector2i.ZERO:
				_bad(item, "%s: frame %d is empty" % [clip.name, i + 1])
				continue
			if used.position.x == 0 or used.position.y == 0 or used.end.x == cell.x:
				_note(item, "%s: frame %d touches its edge, so it may be cut off" % [clip.name, i + 1])
			feet.append(used.end.y)
			if c == 0 and i == 0 and num(owner_.spec, "height") > 0:
				_compare(item, "high", used.size.y / scale, owner_.spec.height, "px", 0.08)
		if clip.get("loop", false) and not feet.is_empty() and feet.max() - feet.min() > maxi(2, cell.y / 40):
			_note(item, "%s: the lowest point moves by %d px between frames. If it stands on the ground, it will seem to hop" % [clip.name, feet.max() - feet.min()])

# ---- sound ----

func _sounds(item: Dictionary, path: String) -> void:
	var count := maxi(1, int(num(item.spec, "variants", 1)))
	if count > 1 and not "{n}" in path:
		_bad(item, "%d variants need {n} in the file name, such as step_{n}.wav" % count)
		return
	var here := 0
	for i in range(1, count + 1):
		var one := path.replace("{n}", str(i))
		if FileAccess.file_exists(one):
			here += 1
			_sound(item, one)
	item.measured.here = here == count
	if here > 0 and here < count:
		_bad(item, "%d of %d variants are there" % [here, count])

func _sound(item: Dictionary, path: String) -> void:
	var real := ProjectSettings.globalize_path(path)
	var stream: AudioStream
	match path.get_extension().to_lower():
		"wav": stream = AudioStreamWAV.load_from_file(real)
		"ogg": stream = AudioStreamOggVorbis.load_from_file(real)
		"mp3": stream = AudioStreamMP3.load_from_file(real)
	if stream == null:
		_bad(item, "%s cannot be opened" % path.get_file())
		return
	var name_ := path.get_file()
	if num(item.spec, "seconds") > 0 and stream.get_length() > num(item.spec, "seconds") * 1.1:
		_bad(item, "%s is %.2f s long, the brief says %.2f" % [name_, stream.get_length(), item.spec.seconds])
	if not stream is AudioStreamWAV or stream.format != AudioStreamWAV.FORMAT_16_BITS:
		return
	var step := 4 if stream.stereo else 2
	var peak := 0
	var starts := -1
	for i in range(0, stream.data.size() - 1, step):
		var value := absi(stream.data.decode_s16(i))
		peak = maxi(peak, value)
		if starts < 0 and value > 650:   # -34 dB
			starts = i / step
	if peak == 0:
		_bad(item, "%s is silent" % name_)
		return
	var db := linear_to_db(peak / 32768.0)
	item.measured[name_] = "%.2f s, peak %.1f dB" % [stream.get_length(), db]
	if db > num(item.spec, "peak_db", SOUND_PEAK) + 0.1:
		_bad(item, "%s peaks at %.1f dB, at most %.1f" % [name_, db, num(item.spec, "peak_db", SOUND_PEAK)])
	if not item.spec.get("loop", false) and starts / float(stream.mix_rate) > 0.03:
		_bad(item, "%s begins with %.0f ms of silence, so it is heard too late. Cut it off" % [name_, starts * 1000.0 / stream.mix_rate])
