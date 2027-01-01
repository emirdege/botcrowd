extends SceneTree
## Reads the project and its export settings and says what would stop it on Google Play or the App Store.
## godot --headless --path GAME --script res://addons/botcrowd/release.gd
## It changes nothing and sends nothing. The store rules below were read on 2026-12-30 at the pages named beside
## them. If that is more than three months ago, open the pages and check the numbers first.

const PLAY_TARGET := 36            # https://developer.android.com/google/play/requirements/target-sdk
const PLAY_BILLING := "8"          # 8 until 31 August 2027: https://developer.android.com/google/play/billing/deprecation-faq
const PAGES_16K := "1 February 2027"   # https://developer.android.com/16kb-page-size
const IOS_LEAST := 13.0            # https://developer.apple.com/news/upcoming-requirements/
# What Godot's own Android template targets if the project does not say (platform/android/java/app/config.gradle).
const GODOT_TARGET := {5: 35, 6: 35, 7: 36, 8: 36}

const Alone := preload("alone.gd")
var stops := 0
var looks := 0

func _initialize() -> void:
	_general()
	var presets := ConfigFile.new()
	if presets.load("res://export_presets.cfg") != OK:
		_say("STOP", "there are no export settings yet. Make them in Godot: Project > Export > Add")
	else:
		var seen := {}
		for section in presets.get_sections():
			if section.count(".") == 1:
				var platform: String = presets.get_value(section, "platform", "")
				if not platform in ["Android", "iOS"]:
					continue
				var get_ := func(key: String, other: Variant = "") -> Variant: return presets.get_value(section + ".options", key, other)
				print("BOTCROWD -- %s (%s)" % [presets.get_value(section, "name", ""), platform])
				seen[platform] = true
				if platform == "Android":
					_android(get_)
				else:
					_ios(get_)
		if seen.is_empty():
			_say("STOP", "no Android or iOS export settings yet")
	print("BOTCROWD %d would stop a release, %d to look at. These are the settings. A finished build can differ, because addons bring their own" % [stops, looks])
	quit()

func _say(kind: String, what: String) -> void:
	stops += 1 if kind == "STOP" else 0
	looks += 1 if kind == "look" else 0
	print("BOTCROWD %s  %s" % [kind, what])

func _general() -> void:
	print("BOTCROWD -- project")
	var p := func(key: String, other: Variant = "") -> Variant: return ProjectSettings.get_setting(key, other)
	if p.call("display/window/stretch/mode", "disabled") == "disabled":
		_say("STOP", "the picture does not grow with the screen. Set display/window/stretch/mode to canvas_items")
	elif p.call("display/window/stretch/aspect", "keep") == "keep":
		_say("look", "stretch aspect is keep, so tall phones show black bars. With expand, tie the interface to the edges")
	var turn: int = p.call("display/window/handheld/orientation", 0)
	var w: int = p.call("display/window/size/viewport_width")
	var h: int = p.call("display/window/size/viewport_height")
	if (turn in [0, 2, 4]) != (w >= h) and turn != 6:
		_say("STOP", "the phone is held %s, but the picture is %dx%d" % ["sideways" if turn in [0, 2, 4] else "upright", w, h])
	var renderer: String = p.call("rendering/renderer/rendering_method.mobile", p.call("rendering/renderer/rendering_method", "forward_plus"))
	if renderer == "forward_plus":
		_say("look", "the Forward+ renderer is set for phones too. Mobile or Compatibility is made for them")
	if not p.call("rendering/textures/vram_compression/import_etc2_astc", false) and renderer != "gl_compatibility":
		_say("look", "ETC2/ASTC textures are off. Compressed 3D textures need them on phones, and the export asks for them")
	var code: String = "\n".join(Alone.code().values())
	var actions := 0
	for action in InputMap.get_actions():
		actions += 0 if action.begins_with("ui_") else 1
	var touch := "InputEventScreen" in code or "InputEventMouse" in code or "TouchScreenButton" in code or "VirtualJoystick" in code or "_gui_input" in code or ".pressed.connect" in code
	if not touch and not _in_scenes(["TouchScreenButton", "VirtualJoystick", "Button\"", "signal=\"pressed\""]):
		_say("STOP", "nothing in the game answers to touch%s" % (", only to %d keyboard or gamepad actions" % actions if actions else ""))
	if ("Input.is_key_pressed" in code or "is_action" in code) and not _in_scenes(["TouchScreenButton", "VirtualJoystick"]) and not "TouchScreenButton" in code and not "Input.action_press" in code and not "VirtualJoystick" in code:
		_say("look", "the game listens to keys or actions, and there are no buttons on the screen that press them")
	if not "get_display_safe_area" in code:
		_say("look", "the game never asks where the camera cut-out is: DisplayServer.get_display_safe_area()")
	if "http://" in code:
		_say("look", "the code has an http:// address. Phones block these, use https://")
	# Buttons that only the maker needs. Fine if the function asks for a debug build before it makes them.
	var cheats := RegEx.create_from_string("(?i)\\btext\\s*=\\s*(tr\\()?\"[^\"]*\\b(cheat|debug|for testing|skip level|unlock all|reset save|add \\d+ coins|days? away)\\b[^\"]*\"")
	for file: String in Alone.code():
		var lines: PackedStringArray = Alone.code()[file].split("\n")
		var asked := false
		for line in lines:
			line = line.get_slice("#", 0) if not "\"" in line.get_slice("#", 0) or line.strip_edges().begins_with("#") else line
			if line.begins_with("func ") or line.begins_with("static func "):
				asked = false
			asked = asked or "is_debug_build" in line or "has_feature(\"debug\")" in line
			var one := cheats.search(line)
			if one and not asked:
				_say("look", "%s has a button for testing that players would see too: %s. Show it only if OS.is_debug_build()" % [file, one.get_string().strip_edges()])
				break
	var secrets := RegEx.create_from_string("(?i)(api[_-]?key|secret|password|token)\\s*:?=\\s*\"[A-Za-z0-9_\\-]{16,}\"")
	for file: String in Alone.code():
		if secrets.search(Alone.code()[file]):
			_say("look", "%s seems to hold a key or password. Anyone can read it in a released game" % file)

func _android(get_: Callable) -> void:
	var gradle: bool = get_.call("gradle_build/use_gradle_build", false)
	var minor: int = Engine.get_version_info().minor
	var set_: String = str(get_.call("gradle_build/target_sdk", ""))
	var target: int = int(set_) if set_.is_valid_int() else GODOT_TARGET.get(minor, PLAY_TARGET)
	if target < PLAY_TARGET:
		_say("STOP", "the game would target Android API %d%s. Google Play asks for %d. Turn on the Gradle build and set target_sdk, or use a newer Godot" % [target, " (the default of Godot 4.%d)" % minor if set_ == "" else "", PLAY_TARGET])
	if int(get_.call("gradle_build/export_format", 0)) != 1:
		_say("STOP", "the format is APK. Google Play takes new games only as AAB, which needs the Gradle build. APK is fine for trying it on your own phone")
	elif not gradle:
		_say("STOP", "AAB needs gradle_build/use_gradle_build")
	if not get_.call("architectures/arm64-v8a", true):
		_say("STOP", "arm64-v8a is off. Google Play asks for 64-bit")
	var name_: String = get_.call("package/unique_name", "")
	if "example" in name_ or "$genname" in name_ or name_ == "":
		_say("STOP", "the package name is \"%s\". Choose your own, it can never be changed after the release" % name_)
	if str(get_.call("version/name", "")) == "":
		_say("look", "version/name is empty")
	if ProjectSettings.get_setting("application/config/icon", "") == "" and get_.call("launcher_icons/main_192x192", "") == "":
		_say("STOP", "there is no icon")
	else:
		_icons(get_)
	_rest(get_)

func _icons(get_: Callable) -> void:
	for icon: String in ["launcher_icons/main_192x192", "launcher_icons/adaptive_foreground_432x432"]:
		if get_.call(icon, "") == "":
			_say("look", "%s is empty, so the project icon is stretched into it" % icon)

func _rest(get_: Callable) -> void:
	var asked: Array = []
	for right: String in ["access_fine_location", "access_coarse_location", "camera", "record_audio", "read_contacts", "read_external_storage", "write_external_storage", "manage_external_storage", "read_phone_state", "query_all_packages", "system_alert_window", "read_sms", "send_sms"]:
		if get_.call("permissions/" + right, false):
			asked.append(right)
	if not asked.is_empty():
		_say("look", "the game asks for %s. Each one must be needed by something the player sees" % ", ".join(asked))
	var code := "\n".join(Alone.code().values())
	if ("HTTPRequest" in code or "HTTPClient" in code or "WebSocket" in code) and not get_.call("permissions/internet", false):
		_say("STOP", "the code uses the internet, but the internet permission is off")
	var libraries := _native()
	if not libraries.is_empty():
		_say("look", "native libraries: %s. Updates must support 16 KB memory pages from %s. Ask their pages for that" % [", ".join(libraries), PAGES_16K])
	if _has("billing") or _has("iap"):
		_say("look", "something for purchases is in addons. Google Play asks for Billing Library %s or newer" % PLAY_BILLING)
	if FileAccess.file_exists("res://.gitignore") and DirAccess.dir_exists_absolute("res://.git"):
		for file in DirAccess.get_files_at("res://"):
			if file.get_extension() in ["keystore", "jks"] and not "*.%s" % file.get_extension() in FileAccess.get_file_as_string("res://.gitignore") and not file in FileAccess.get_file_as_string("res://.gitignore"):
				_say("STOP", "%s lies in the project and .gitignore does not leave it out. Whoever has it can sign as you" % file)

func _ios(get_: Callable) -> void:
	if str(get_.call("application/app_store_team_id", "")) == "":
		_say("STOP", "application/app_store_team_id is empty. It comes with the Apple Developer Program")
	var id: String = get_.call("application/bundle_identifier", "")
	if id == "" or "example" in id:
		_say("STOP", "the bundle identifier is \"%s\". Choose your own" % id)
	var least := str(get_.call("application/min_ios_version", "14.0"))
	if least.to_float() < IOS_LEAST:
		_say("STOP", "min_ios_version is %s. Apple asks for %d or later" % [least, IOS_LEAST])
	if get_.call("icons/icon_1024x1024", "") == "" and get_.call("icons/app_store_1024x1024", "") == "":
		_say("STOP" if ProjectSettings.get_setting("application/config/icon", "") == "" else "look", "the 1024x1024 icon is empty")
	for key: String in ["privacy/camera_usage_description", "privacy/microphone_usage_description", "privacy/photolibrary_usage_description"]:
		if str(get_.call(key, "")) != "":
			_say("look", "%s is filled in, so Apple expects the game to use it" % key)
	if _has("admob") or _has("ads"):
		if not "NSUserTrackingUsageDescription" in str(get_.call("application/additional_plist_content", "")) + "".join(_plists()):
			_say("look", "there seems to be an ad addon, but no NSUserTrackingUsageDescription. Apple wants the question before ads follow people across apps")
	print("BOTCROWD note  a build for the App Store needs a Mac, or a service that has one, with Xcode 26 or newer")

func _has(part: String) -> bool:
	return Array(DirAccess.get_directories_at("res://addons")).any(func(d: String) -> bool: return part in d.to_lower())

func _native() -> Array:
	var list := []
	for addon in DirAccess.get_directories_at("res://addons"):
		if _find("res://addons/" + addon, ["gdextension", "aar", "so"]):
			list.append(addon)
	return list

func _find(folder: String, kinds: Array) -> bool:
	return Array(DirAccess.get_files_at(folder)).any(func(f: String) -> bool: return f.get_extension() in kinds) \
		or Array(DirAccess.get_directories_at(folder)).any(func(d: String) -> bool: return _find(folder.path_join(d), kinds))

func _plists() -> Array:
	return Array(DirAccess.get_files_at("res://ios/plugins")).map(func(f: String) -> String: return FileAccess.get_file_as_string("res://ios/plugins/" + f))

func _in_scenes(words: Array, folder := "res://") -> bool:
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == "tscn":
			var text := FileAccess.get_file_as_string(folder.path_join(file))
			if words.any(func(word: String) -> bool: return word in text):
				return true
	return Array(DirAccess.get_directories_at(folder)).any(func(d: String) -> bool: return not d.begins_with(".") and not d in ["addons", "botcrowd_out"] and _in_scenes(words, folder.path_join(d)))
