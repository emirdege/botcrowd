extends SceneTree
## Makes one HTML file of the game: a double click opens it in the browser, with nothing to install, and it can be sent to a friend.
## godot --headless --path GAME --script BOTCROWD/addons/botcrowd/one_file.gd -- out=res://PLAY.html download=yes
##   out=           where to put it (default: PLAY.html in the project)
##   download=yes   fetches the missing part of Godot for the web, about 10 MB instead of the whole 1 GB package. Needs curl
##   final=yes      without the pretend store and the test buttons. Default: a version for trying
##   zip=yes        also PLAY.zip, which itch.io takes as a browser game
## Adds a preset called Web to export_presets.cfg if there is none for the web. The game has to use the Compatibility renderer.

const RELEASE := "https://github.com/godotengine/godot/releases/download/%s/Godot_v%s_export_templates.tpz"
const PRESET := """[preset.%d]

name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="*.json"
exclude_filter="botcrowd_out/*,addons/botcrowd/*,PLAY.html,PLAY.zip"

[preset.%d.options]

variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
"""
const TYPES := {"wasm": "application/wasm", "pck": "application/octet-stream", "js": "text/javascript"}

var o := {"out": "res://PLAY.html", "download": "no", "final": "no", "zip": "no"}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	quit(0 if _make() else 1)

func _make() -> bool:
	if str(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method.web")) != "gl_compatibility":
		return _no("the web needs the Compatibility renderer: rendering/renderer/rendering_method.web")
	var template := "web_nothreads_%s.zip" % ("release" if o.final == "yes" else "debug")
	var v := Engine.get_version_info()
	var number := "%d.%d" % [v.major, v.minor] + (".%d" % v.patch if v.patch else "")
	var home := OS.get_data_dir()
	var folder := home.path_join("Godot" if OS.has_feature("windows") or OS.has_feature("macos") else "godot").path_join("export_templates/%s.%s" % [number, v.status])
	if not FileAccess.file_exists(folder.path_join(template)):
		if o.download != "yes":
			return _no("Godot's part for the web is missing. Add download=yes, or in the editor: Editor > Manage Export Templates")
		if not _fetch(RELEASE % [number + "-" + v.status, number + "-" + v.status], "templates/" + template, folder.path_join(template)):
			return false
		if not FileAccess.file_exists(folder.path_join("version.txt")):
			_store(folder.path_join("version.txt"), "%s.%s" % [number, v.status])
	var web := _preset()
	var work := OS.get_cache_dir().path_join("botcrowd_web_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(work)
	var said: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--export-%s" % ("release" if o.final == "yes" else "debug"), web, work.path_join("index.html")], said, true)
	if not FileAccess.file_exists(work.path_join("index.pck")) or not FileAccess.file_exists(work.path_join("index.html")):
		print("".join(PackedStringArray(said)).right(1500))
		_clear(work)
		return _no("the export did not work, see above")
	var out := ProjectSettings.globalize_path(o.out)
	var ok := _pack(work, out)
	if ok and o.zip == "yes":
		var z := ZIPPacker.new()
		z.open(out.get_basename() + ".zip")
		for name_ in DirAccess.get_files_at(work):
			z.start_file(name_)
			z.write_file(FileAccess.get_file_as_bytes(work.path_join(name_)))
			z.close_file()
		z.close()
	_clear(work)
	if ok:
		print("BOTCROWD %s, %.1f MB. Open it and play one round before you send it: this only says that it was made" % [out, FileAccess.get_file_as_bytes(out).size() / 1e6])
	return ok

func _preset() -> String:
	var path := "res://export_presets.cfg"
	var c := ConfigFile.new()
	var count := 0
	if c.load(path) == OK:
		while c.has_section("preset.%d" % count):
			if c.get_value("preset.%d" % count, "platform", "") == "Web":
				return c.get_value("preset.%d" % count, "name")
			count += 1
	var old := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	_store(path, old + ("\n" if old else "") + PRESET % [count, count])
	return "Web"

## The page asks for its parts by name. They are inside of it, packed, and handed over when it asks.
func _pack(from: String, out: String) -> bool:
	var parts := PackedStringArray()
	for name_ in DirAccess.get_files_at(from):
		if name_.get_extension() in ["wasm", "pck"] or name_.ends_with(".worklet.js"):
			var small := FileAccess.get_file_as_bytes(from.path_join(name_)).compress(FileAccess.COMPRESSION_GZIP)
			parts.append("\"%s\":[\"%s\",\"%s\"]" % [name_, TYPES[name_.get_extension()], Marshalls.raw_to_base64(small)])
	var page := FileAccess.get_file_as_string(from.path_join("index.html"))
	var tag := "<script src=\"index.js\"></script>"
	if not tag in page:
		return _no("this version of Godot writes another page than expected")
	var js := FileAccess.get_file_as_string(from.path_join("index.js")).replace("</script", "<\\/script")
	page = page.replace(tag, "<script>const PACKED={" + ",".join(parts) + "};\n" + GIVE + "</script><script>" + js + "</script>")
	for name_ in DirAccess.get_files_at(from):
		if name_.get_extension() == "png":
			page = page.replace("\"%s\"" % name_, "\"data:image/png;base64,%s\"" % Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(from.path_join(name_))))
	return _store(out, page)

const GIVE := """async function unpack(n){const [k,d]=PACKED[n];const raw=Uint8Array.from(atob(d),c=>c.charCodeAt(0));
const s=new Blob([raw]).stream().pipeThrough(new DecompressionStream('gzip'));return new Blob([await new Response(s).arrayBuffer()],{type:k});}
const nameOf=u=>String(u&&u.url||u).split('/').pop().split('?')[0];
const realFetch=window.fetch.bind(window);
window.fetch=async(u,o)=>{const n=nameOf(u);if(PACKED[n]){const b=await unpack(n);return new Response(b,{status:200,headers:{'Content-Type':b.type}});}return realFetch(u,o);};
if(window.AudioWorklet){const add=AudioWorklet.prototype.addModule;AudioWorklet.prototype.addModule=async function(u,o){const n=nameOf(u);return add.call(this,PACKED[n]?'data:text/javascript;charset=utf-8,'+encodeURIComponent(await (await unpack(n)).text()):u,o);};}
"""

## Takes one file out of a large zip on the net without loading the rest: first the list at its end, then that part alone.
func _fetch(url: String, inside: String, to: String) -> bool:
	var head: Array = []
	if OS.execute("curl", ["-sIL", url], head) != 0:
		return _no("curl cannot reach github.com")
	var size := 0
	for line: String in str(head[0]).split("\n"):
		if line.to_lower().begins_with("content-length:"):
			size = int(line.get_slice(":", 1))
	var end := _range(url, maxi(0, size - 65536), size - 1)
	var at := end.size() - 22
	while at >= 0 and end.decode_u32(at) != 0x06054b50:
		at -= 1
	if at < 0:
		return _no("no package for this version of Godot at " + url)
	var start := end.decode_u32(at + 16)
	var list := _range(url, start, start + end.decode_u32(at + 12) - 1)
	at = 0
	while at + 46 < list.size() and list.decode_u32(at) == 0x02014b50:
		var name_size := list.decode_u16(at + 28)
		var whole := 46 + name_size + list.decode_u16(at + 30) + list.decode_u16(at + 32)
		if list.slice(at + 46, at + 46 + name_size).get_string_from_utf8() == inside:
			var entry := list.slice(at, at + whole)
			var from := entry.decode_u32(42)
			print("BOTCROWD fetching %s, %.0f MB" % [inside.get_file(), entry.decode_u32(20) / 1e6])
			var first := _range(url, from, from + 29)
			var part := _range(url, from, from + 30 + first.decode_u16(26) + first.decode_u16(28) + entry.decode_u32(20) - 1)
			# A small zip with only this file, so that Godot can unpack and check it.
			entry.encode_u32(42, 0)
			var tail := PackedByteArray()
			tail.resize(22)
			tail.encode_u32(0, 0x06054b50)
			tail.encode_u16(8, 1)
			tail.encode_u16(10, 1)
			tail.encode_u32(12, entry.size())
			tail.encode_u32(16, part.size())
			DirAccess.make_dir_recursive_absolute(to.get_base_dir())
			var small := FileAccess.open(to + ".part", FileAccess.WRITE)
			if small == null:
				return _no("cannot write to " + to)
			small.store_buffer(part + entry + tail)
			small.close()
			var z := ZIPReader.new()
			var bytes := PackedByteArray()
			if z.open(to + ".part") == OK:
				bytes = z.read_file(inside)
				z.close()
			DirAccess.remove_absolute(to + ".part")
			if bytes.size() != entry.decode_u32(24):
				return _no("the download was not complete. Try again")
			var f := FileAccess.open(to, FileAccess.WRITE)
			f.store_buffer(bytes)
			f.close()
			return true
		at += whole
	return _no("%s is not in the package" % inside)

func _range(url: String, from: int, to: int) -> PackedByteArray:
	var file := OS.get_cache_dir().path_join("botcrowd_part_%d" % OS.get_process_id())
	OS.execute("curl", ["-sfL", "--retry", "3", "-r", "%d-%d" % [from, to], "-o", file, url])
	var bytes := FileAccess.get_file_as_bytes(file)
	DirAccess.remove_absolute(file)
	return bytes

func _store(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return _no("cannot write " + path)
	f.store_string(text)
	f.close()
	return true

func _clear(folder: String) -> void:
	for name_ in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name_))
	DirAccess.remove_absolute(folder)

func _no(why: String) -> bool:
	print("BOTCROWD ", why)
	return false
