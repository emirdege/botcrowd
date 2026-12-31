extends SceneTree
## apk.gd says in plain words what is missing for an Android build. With real=yes it also builds one, where Java and the SDK are.
## godot --headless --path . --script res://example/apk_check.gd     real=yes

const Alone := preload("res://addons/botcrowd/alone.gd")
const WORK := "res://botcrowd_out/apk"
var tried := 0
var bad := 0
var exe := ".exe" if OS.get_name() == "Windows" else ""

func _initialize() -> void:
	var out: String = Alone.folder(WORK)
	Alone.clear(out)      # of the last time
	Alone.folder(WORK)
	var java := out.path_join("java")
	var sdk := out.path_join("sdk")
	var said := _apk(["check=yes", "java=" + out.path_join("nothing"), "sdk=" + out.path_join("nothing")])
	_is("nothing there: both are named, with their pages: " + said[1], said[0] == 1 and "MISSING  Java (OpenJDK 17" in said[1] and "adoptium.net" in said[1] and "MISSING  the Android SDK" in said[1] and "developer.android.com/studio" in said[1])
	for file: String in ["bin/keytool" + exe, "bin/javac" + exe]:
		_put(java.path_join(file), "")
	_put(java.path_join("release"), "JAVA_VERSION=\"11.0.2\"\n")
	_put(sdk.path_join("platform-tools/adb" + exe), "")
	said = _apk(["check=yes", "java=" + java, "sdk=" + sdk])
	_is("an old Java is too old: " + said[1], said[0] == 1 and "Java 11 in" in said[1])
	_is("half an SDK: only the missing half is named", "has no build-tools" in said[1] and not "no platform-tools" in said[1])
	_put(java.path_join("release"), "JAVA_VERSION=\"17.0.9\"\n")
	_put(sdk.path_join("build-tools/35.0.0/apksigner" + (".bat" if exe else "")), "")
	said = _apk(["check=yes", "java=" + java, "sdk=" + sdk])
	_is("both are enough: " + said[1], "ok       Java 17" in said[1] and "ok       Android SDK" in said[1])
	_is("asking changes nothing in the project", not FileAccess.file_exists("res://export_presets.cfg"))
	var game := out.path_join("fails")
	_copy("res://showcase/coin-garden-repaired", game)
	_copy("res://addons/botcrowd", game.path_join("addons/botcrowd"))
	var settings := FileAccess.get_file_as_string(game.path_join("project.godot"))
	said = _apk(["java=" + java, "sdk=" + sdk, "out=res://project.godot"], game)
	_is("only an .apk is replaced: " + said[1], said[0] == 1 and "end in .apk" in said[1] and FileAccess.get_file_as_string(game.path_join("project.godot")) == settings)
	if "real=yes" in OS.get_cmdline_user_args():
		_real(out)
		# Now only the empty files stand in the way, so the export itself fails. What was there before has to be there afterwards.
		_put(game.path_join("build/game.apk"), "the last one")
		said = _apk(["java=" + java, "sdk=" + sdk], game)
		_is("a failed build keeps the last APK and leaves nothing: " + said[1], said[0] == 1 and not "MISSING" in said[1] and FileAccess.get_file_as_string(game.path_join("build/game.apk")) == "the last one" and not FileAccess.file_exists(game.path_join("export_presets.cfg")))
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad else 0)

## A whole game, built and signed. Coin Garden, in a copy.
func _real(out: String) -> void:
	var game := out.path_join("game")
	_copy("res://showcase/coin-garden-repaired", game)
	_copy("res://addons/botcrowd", game.path_join("addons/botcrowd"))
	_is("the game can be imported", Alone.import(game) == "")
	var start := Time.get_ticks_msec()
	var said := _apk(["download=yes"], game)
	print("%s\n%d s" % [said[1], (Time.get_ticks_msec() - start) / 1000])
	_is("an APK is made and signed", said[0] == 0 and "signed for trying" in said[1] and FileAccess.file_exists(game.path_join("build/game.apk")))

func _apk(args: Array, project := ProjectSettings.globalize_path("res://")) -> Array:
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", project, "--script", "res://addons/botcrowd/apk.gd", "--"] + args, said, true)
	return [code, "".join(said)]

func _put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for folder in DirAccess.get_directories_at(from):
		_copy(from.path_join(folder), to.path_join(folder))

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
