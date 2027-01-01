"""Is the package ready? GODOT=/path/to/godot python release/check.py
Builds it twice, unpacks it into an empty project, turns the plugin on and tries the three templates."""
import hashlib, json, os, pathlib, re, subprocess, sys, tempfile, zipfile
import pack

ROOT, GODOT = pack.ROOT, os.environ.get("GODOT", "godot")
tried = wrong = 0

def check(what, ok, more=""):
    global tried, wrong
    tried += 1
    wrong += not ok
    print(("ok     " if ok else "WRONG  ") + what, "" if ok else more)

def godot(project, *args):
    r = subprocess.run([GODOT, "--headless", *args], cwd=project, capture_output=True, timeout=300)
    return r.returncode, (r.stdout + r.stderr).decode("utf8", "replace")

BAD = re.compile(r"SCRIPT ERROR|Parse Error|Unable to load addon|Failed to load script")
v = pack.version()
plugin = json.loads((ROOT / ".claude-plugin/plugin.json").read_text("utf8"))["version"]
newest = re.search(r"^## (\S+)", (ROOT / "CHANGELOG.md").read_text("utf8"), re.M)[1]
check(f"one version everywhere: {v}", v == plugin == newest, f"plugin.cfg {v}, plugin.json {plugin}, CHANGELOG {newest}")
check("the license is the same in both places", (ROOT / "LICENSE").read_text("utf8") == (ROOT / "addons/botcrowd/LICENSE").read_text("utf8"))

with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
    t = pathlib.Path(t)
    one, two = pack.pack(t / "a"), pack.pack(t / "b")
    check("twice packed, twice the same", hashlib.sha256(one.read_bytes()).digest() == hashlib.sha256(two.read_bytes()).digest())
    names = zipfile.ZipFile(one).namelist()
    check(f"{len(names)} files, all in addons/botcrowd, license and guide among them", all(n.startswith("addons/botcrowd/") for n in names) and {"addons/botcrowd/LICENSE", "addons/botcrowd/README.md", "addons/botcrowd/plugin.cfg"} <= set(names))
    game = t / "game"
    game.mkdir()
    zipfile.ZipFile(one).extractall(game)
    (game / "project.godot").write_text('config_version=5\n\n[application]\n\nconfig/name="Botcrowd package check"\n\n[editor_plugins]\n\nenabled=PackedStringArray("res://addons/botcrowd/plugin.cfg")\n', "utf8")
    for when in ["first", "second"]:
        for again in range(3):  # Godot 4.5 itself now and then crashes on macOS while its editor closes. Only that is tried again
            code, said = godot(game, "--editor", "--quit-after", "200", "--path", ".")
            if code == 0 or "Pure virtual function called" not in said or BAD.search(said):
                break
            print(f"note   Godot crashed by itself (try {again + 1})")
        check(f"the {when} start of the editor with the plugin", code == 0 and not BAD.search(said), said[-1500:])
    for name in ["match3", "platform", "idle"]:
        code, said = godot(game, "--path", ".", "--script", "res://addons/botcrowd/check_adapter.gd", "--", f"adapter=res://addons/botcrowd/templates/{name}/adapter.gd")
        check(f"the {name} template from the package", code == 0 and "PROBLEM" not in said and not BAD.search(said), said[-1500:])
    for name, script, report in [("match3", "run", "report.html"), ("platform", "run", "report.html"), ("idle", "idle", "idle/idle.md")]:
        page = game / "botcrowd_out" / report
        page.unlink(missing_ok=True)
        more = ["n=1", "workers=2"] if script == "run" else []
        code, said = godot(game, "--path", ".", "--script", f"res://addons/botcrowd/{script}.gd", "--", f"adapter=res://addons/botcrowd/templates/{name}/adapter.gd", *more)
        check(f"bots play {name} and write a report", code == 0 and page.exists() and not BAD.search(said), said[-1500:])

print(f"BOTCROWD {tried} checks, {wrong} wrong")
sys.exit(1 if wrong else 0)
