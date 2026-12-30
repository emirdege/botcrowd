extends RefCounted
## Reads library cards and writes result tables. Shared by grow.gd and contest.gd.

## All cards in a folder that have a model: [{"title", "script"}]; empty if something is wrong.
static func models(folder: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(folder):
		printerr("BOTCROWD no such folder: ", folder)
		return list
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() != "md":
			continue
		var card := front_matter(folder.path_join(file))
		if not card.has("model"):
			continue
		var script: GDScript = load(folder.path_join(card.model))
		if script == null or not script.can_instantiate():
			printerr("BOTCROWD cannot load the model of ", file)
			return []
		list.append({"title": card.get("title", file), "script": script})
	if list.is_empty():
		printerr("BOTCROWD no cards with a model in ", folder)
	return list

static func front_matter(path: String) -> Dictionary:
	var parts := FileAccess.get_file_as_string(path).replace("\r", "").split("---\n")
	var d := {}
	if parts.size() > 2:
		for line in parts[1].split("\n"):
			var kv := line.split(": ", true, 1)
			if kv.size() == 2:
				d[kv[0].strip_edges()] = kv[1].strip_edges()
	return d

static func options(defaults: Dictionary) -> Dictionary:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			defaults[kv[0]] = kv[1]
	return defaults

static func write(path: String, lines: Array[String]) -> void:
	var out := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	FileAccess.open(out.get_base_dir().path_join(".gdignore"), FileAccess.WRITE).close()
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("\n".join(lines))

static func median(values: Array) -> float:
	values.sort()
	return (values[(values.size() - 1) / 2] + values[values.size() / 2]) / 2.0
