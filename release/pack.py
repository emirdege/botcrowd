"""Packs addons/botcrowd into one ZIP for the Godot Asset Store: python release/pack.py [folder]
The same files always give the same ZIP, on every system."""
import pathlib, re, subprocess, sys, zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent

def version():
    return re.search(r'^version="(.+)"', (ROOT / "addons/botcrowd/plugin.cfg").read_text("utf8"), re.M)[1]

def pack(folder):
    names = subprocess.run(["git", "ls-files", "addons/botcrowd"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\n")
    out = pathlib.Path(folder) / f"botcrowd-{version()}.zip"
    out.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_STORED) as z:      # stored, because compressors differ between systems
        for name in sorted(filter(None, names)):
            data = (ROOT / name).read_bytes()
            if b"\0" not in data:
                data = data.replace(b"\r\n", b"\n")      # Git on Windows writes other line ends
            info = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o644 << 16
            z.writestr(info, data)
    return out

if __name__ == "__main__":
    print(pack(sys.argv[1] if len(sys.argv) > 1 else ROOT / "botcrowd_out"))
