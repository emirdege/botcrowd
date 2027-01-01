extends "one_file.gd"
## Makes an APK to try the game on an Android phone, or says in plain words what is missing for it and where it comes from.
## godot --headless --path GAME --script res://addons/botcrowd/apk.gd -- download=yes
##   out=           where to put it (default: build/game.apk in the project)
##   check=yes      only say what is there and what is missing
##   download=yes   fetches the missing part of Godot for Android instead of the whole 1 GB package. Needs curl
##   java= sdk=     folders of Java and of the Android SDK. Default: what Godot's editor settings, JAVA_HOME and ANDROID_HOME say
## Installs no programs and changes no settings of Godot. The file is signed with a key made here only for trying, kept in Godot's data
## folder under botcrowd/, so that the next version can be installed over the last one. Google Play does not accept that key.
## Adds a preset called Android to export_presets.cfg if there is none for Android, but only if the APK could be made.

const JAVA_AT := "https://adoptium.net/temurin/releases/?version=17"
const SDK_AT := "https://developer.android.com/studio"
const HOW_AT := "https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html"
const JAVA_LEAST := 17
const ANDROID := """[preset.%d]

name="Android"
platform="Android"
runnable=true
export_filter="all_resources"
include_filter="*.json"
exclude_filter="botcrowd_out/*,addons/botcrowd/*,PLAY.html,PLAY.zip"

[preset.%d.options]

gradle_build/use_gradle_build=false
architectures/armeabi-v7a=false
architectures/arm64-v8a=true
"""
var exe := ".exe" if OS.get_name() == "Windows" else ""
var missing := 0

func _make() -> bool:
	return false      # that is the web page of one_file.gd

func _initialize() -> void:
	o = {"out": "res://build/game.apk", "check": "no", "download": "no", "java": "", "sdk": ""}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	if o.out.get_extension().to_lower() != "apk":      # whatever is there gets replaced
		_no("out= has to end in .apk")
		quit(1)
		return
	quit(0 if _build() else 1)

func _build() -> bool:
	var v := Engine.get_version_info()
	var number := "%d.%d" % [v.major, v.minor] + (".%d" % v.patch if v.patch else "")
	var data := OS.get_data_dir().path_join("Godot" if OS.has_feature("windows") or OS.has_feature("macos") else "godot")
	var place := "export_templates/%s.%s" % [number, v.status]
	var template := data.path_join(place).path_join("android_debug.apk")
	var java := _java()
	var sdk := _sdk()
	if FileAccess.file_exists(template):
		print("BOTCROWD ok       Godot's part for Android")
	elif o.download == "yes" and o.check != "yes" and missing == 0:
		if not _fetch(RELEASE % [number + "-" + v.status, number + "-" + v.status], "templates/android_debug.apk", template):
			return false
		if not FileAccess.file_exists(template.get_base_dir().path_join("version.txt")):
			_store(template.get_base_dir().path_join("version.txt"), "%s.%s" % [number, v.status])
	else:
		_missing("Godot's part for Android", "Add download=yes, or in the editor: Editor > Manage Export Templates")
	if missing:
		print("BOTCROWD %d things are missing, so there is no APK yet. How it all fits together: %s" % [missing, HOW_AT])
		if number.naturalnocasecmp_to("4.8") >= 0:
			print("BOTCROWD note     Godot 4.8 and newer can fetch Java and the SDK: Project > Setup Android Build")
		return false
	if o.check == "yes":
		print("BOTCROWD everything for an APK is there")
		return true
	var key := data.path_join("botcrowd/try.keystore")
	if not FileAccess.file_exists(key) and not _key(java, key):
		return false
	return _export(data, place, template, java, sdk, key)

func _missing(what: String, how: String) -> void:
	missing += 1
	print("BOTCROWD MISSING  %s. %s" % [what, how])

## The value of one of Godot's own editor settings. It is only read, never changed.
func _setting(name_: String) -> String:
	var v := Engine.get_version_info()
	var file := OS.get_config_dir().path_join("Godot" if OS.has_feature("windows") or OS.has_feature("macos") else "godot").path_join("editor_settings-%d.%d.tres" % [v.major, v.minor])
	if not FileAccess.file_exists(file):
		return ""
	var found := RegEx.create_from_string("(?m)^export/android/%s = \"(.*)\"" % name_).search(FileAccess.get_file_as_string(file))
	return found.get_string(1).c_unescape() if found else ""

## The folder of Java, or "".
func _java() -> String:
	var old := ""
	for folder: String in ([o.java] if o.java else [_setting("java_sdk_path"), OS.get_environment("JAVA_HOME")]):
		if folder == "" or not FileAccess.file_exists(folder.path_join("bin/keytool" + exe)) or not FileAccess.file_exists(folder.path_join("bin/javac" + exe)):
			continue
		var found := RegEx.create_from_string("JAVA_VERSION=\"(\\d+)").search(FileAccess.get_file_as_string(folder.path_join("release")) if FileAccess.file_exists(folder.path_join("release")) else "")
		var version := int(found.get_string(1)) if found else 0
		if version >= JAVA_LEAST:
			print("BOTCROWD ok       Java %d in %s" % [version, folder])
			return folder
		old = "Java %s in %s is too old or of unknown age" % [version if version else "?", folder]
	_missing("Java (OpenJDK 17 or newer)" + (": " + old if old else ""), "From %s, then set it in Godot: Editor Settings > Export > Android > Java SDK Path" % JAVA_AT)
	return ""

## The folder of the Android SDK, or "".
func _sdk() -> String:
	var home := OS.get_environment("USERPROFILE" if OS.get_name() == "Windows" else "HOME")
	var usual: String = {"Windows": OS.get_environment("LOCALAPPDATA").path_join("Android/Sdk"), "macOS": home.path_join("Library/Android/sdk")}.get(OS.get_name(), home.path_join("Android/Sdk"))
	var half := ""
	for folder: String in ([o.sdk] if o.sdk else [_setting("android_sdk_path"), OS.get_environment("ANDROID_HOME"), OS.get_environment("ANDROID_SDK_ROOT"), usual]):
		if folder == "" or not DirAccess.dir_exists_absolute(folder):
			continue
		var parts := []
		if not FileAccess.file_exists(folder.path_join("platform-tools/adb" + exe)):
			parts.append("platform-tools")
		if _tool(folder, "apksigner" + (".bat" if exe else "")) == "":
			parts.append("build-tools")
		if parts.is_empty():
			print("BOTCROWD ok       Android SDK in ", folder)
			return folder
		half = "The one in %s has no %s" % [folder, " and no ".join(parts)]
	_missing("the Android SDK" + (". " + half if half else ""), "It comes with Android Studio, %s: open it once and let it set itself up. Then set it in Godot: Editor Settings > Export > Android > Android SDK Path" % SDK_AT)
	return ""

## A program from the newest build tools, or "".
func _tool(sdk: String, name_: String) -> String:
	var all := Array(DirAccess.get_directories_at(sdk.path_join("build-tools"))) if DirAccess.dir_exists_absolute(sdk.path_join("build-tools")) else []
	all.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) > 0)
	for version: String in all:
		if FileAccess.file_exists(sdk.path_join("build-tools").path_join(version).path_join(name_)):
			return sdk.path_join("build-tools").path_join(version).path_join(name_)
	return ""

## The same key that Android's own tools make for trying. Its password is known to everybody.
func _key(java: String, to: String) -> bool:
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	var said := []
	OS.execute(java.path_join("bin/keytool" + exe), ["-genkeypair", "-keyalg", "RSA", "-keysize", "2048", "-alias", "androiddebugkey", "-keypass", "android", "-keystore", to, "-storepass", "android", "-dname", "CN=Android Debug,O=Android,C=US", "-validity", "9999"], said, true)
	if not FileAccess.file_exists(to):
		return _no("the key for trying could not be made:\n" + "".join(PackedStringArray(said)).right(600))
	print("BOTCROWD made a key only for trying: ", to)
	return true

## Godot takes the folders of Java and the SDK only from its editor settings. So it runs with a home of its own that has them.
func _export(data: String, place: String, template: String, java: String, sdk: String, key: String) -> bool:
	var presets := "res://export_presets.cfg"
	var had := FileAccess.file_exists(presets)
	var old := FileAccess.get_file_as_bytes(presets) if had else PackedByteArray()
	var preset := _android_preset()
	if preset == "":
		return _no("export_presets.cfg cannot be read, so nothing was changed. Open the export settings in the editor first")
	var home := OS.get_cache_dir().path_join("botcrowd_apk_%d" % OS.get_process_id())
	var mac := OS.get_name() == "macOS"
	var inside := home.path_join("Library/Application Support" if mac else "").path_join(data.get_file())
	DirAccess.make_dir_recursive_absolute(inside.path_join(place))
	var made := home.path_join("game.apk")      # an old one must neither pass for the new one nor get lost if this one fails
	DirAccess.copy_absolute(template, inside.path_join(place).path_join("android_debug.apk"))
	_store(inside.path_join(place).path_join("version.txt"), place.get_file())
	var v := Engine.get_version_info()
	_store(inside.path_join("editor_settings-%d.%d.tres" % [v.major, v.minor]), "[gd_resource type=\"EditorSettings\" format=3]\n\n[resource]\nexport/android/java_sdk_path = \"%s\"\nexport/android/android_sdk_path = \"%s\"\n" % [java.c_escape(), sdk.c_escape()])
	for name_: String in ["APPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME"] + (["HOME"] if mac else []):
		OS.set_environment(name_, home)
	OS.set_environment("GODOT_ANDROID_KEYSTORE_DEBUG_PATH", key)
	OS.set_environment("GODOT_ANDROID_KEYSTORE_DEBUG_USER", "androiddebugkey")
	OS.set_environment("GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD", "android")
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--export-debug", preset, made], said, true)
	OS.set_environment("JAVA_HOME", java)
	var wrong := _wrong(made, sdk, code, "".join(PackedStringArray(said)))
	var out := ProjectSettings.globalize_path(o.out)
	if wrong == "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if DirAccess.copy_absolute(made, out) != OK:
			wrong = "%s cannot be written" % out
	preload("alone.gd").clear(home)
	if wrong:
		if had:
			var f := FileAccess.open(presets, FileAccess.WRITE)
			f.store_buffer(old)
			f.close()
		else:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(presets))
		return _no(wrong)
	print("BOTCROWD %s, %.1f MB, signed for trying" % [out, FileAccess.get_file_as_bytes(out).size() / 1e6])
	print("BOTCROWD Send it to the phone, open it there and allow the installation. With a cable: \"%s\" install -r \"%s\". Nobody has seen it on a phone yet" % [sdk.path_join("platform-tools/adb" + exe), out])
	return true

## What is wrong with the APK that was made, or "".
func _wrong(made: String, sdk: String, code: int, text: String) -> String:
	if code != 0 or not FileAccess.file_exists(made):
		var first := Array(text.split("\n")).filter(func(line: String) -> bool: return "ERROR" in line or "rror:" in line)
		return "the export did not work:\n" + ("\n".join(first.slice(0, 6)) if first else text.right(1500))
	var zip := ZIPReader.new()
	var files := zip.get_files() if zip.open(made) == OK else PackedStringArray()
	zip.close()
	if not Array(files).any(func(f: String) -> bool: return f.begins_with("lib/arm64-v8a/")):
		return "the APK has no part for today's phones (arm64-v8a). Turn it on in the export settings"
	var said := []
	if OS.execute(_tool(sdk, "apksigner" + (".bat" if exe else "")), ["verify", made], said, true) != 0:
		return "the APK is not signed as a phone wants it:\n" + "".join(PackedStringArray(said)).right(600)
	return ""

## The name of the preset for Android, a new one if there is none. "": the file cannot be read.
func _android_preset() -> String:
	var path := "res://export_presets.cfg"
	var c := ConfigFile.new()
	var count := 0
	if FileAccess.file_exists(path):
		if c.load(path) != OK:
			return ""
		while c.has_section("preset.%d" % count):
			if c.get_value("preset.%d" % count, "platform", "") == "Android":
				return c.get_value("preset.%d" % count, "name")
			count += 1
	var old := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	_store(path, old + ("\n" if old else "") + ANDROID % [count, count])
	return "Android"
