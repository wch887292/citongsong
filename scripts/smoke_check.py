import json
import os
import re
import subprocess
import sys
import wave

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
MAIN = os.path.join(ROOT, "app", "src", "main")
JAVA = os.path.join(MAIN, "java")
ASSETS = os.path.join(MAIN, "assets")

issues = []


def add(level, msg):
    issues.append((level, msg))
    print(f"[{level}] {msg}")


def read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


KOTLIN_FILES = []
for dirpath, _, filenames in os.walk(JAVA):
    for fn in filenames:
        if fn.endswith(".kt"):
            KOTLIN_FILES.append(os.path.join(dirpath, fn))

print(f"Scanning {len(KOTLIN_FILES)} Kotlin files, assets at {ASSETS}")

for kt in KOTLIN_FILES:
    text = read(kt)
    rel = os.path.relpath(kt, JAVA).replace("\\", "/")
    pkg = re.search(r"^package\s+([\w.]+)", text, re.M)
    if not pkg:
        add("ERROR", f"{rel}: missing package declaration")
    else:
        expected = os.path.dirname(rel).replace("/", ".")
        if expected and pkg.group(1) != expected:
            add("ERROR", f"{rel}: package '{pkg.group(1)}' != dir '{expected}'")

manifest = read(os.path.join(MAIN, "AndroidManifest.xml"))
for cls in [".MainActivity", ".media.PlaybackService", ".CitonSongApp"]:
    fqcn = "com.citonsong.app." + cls.lstrip(".")
    path = os.path.join(JAVA, fqcn.replace(".", "/") + ".kt")
    if not os.path.exists(path):
        add("ERROR", f"Manifest class {cls} -> missing file {path}")

strings_xml = read(os.path.join(MAIN, "res", "values", "strings.xml"))
defined_strings = set(re.findall(r'<string name="([\w.]+)"', strings_xml))
used = set()
for kt in KOTLIN_FILES:
    used |= set(re.findall(r"R\.string\.(\w+)", read(kt)))
used |= set(re.findall(r'@string/([\w.]+)', manifest))
for s in used:
    if s not in defined_strings:
        add("ERROR", f"R.string.{s} referenced but not defined in strings.xml")
print(f"strings: defined={sorted(defined_strings)} used={sorted(used)}")

drawables = {fn.rsplit(".", 1)[0] for fn in os.listdir(os.path.join(MAIN, "res", "drawable"))}
for ref in re.findall(r'@drawable/(\w+)', manifest) + ["ic_launcher_foreground"]:
    if ref not in drawables:
        add("ERROR", f"@drawable/{ref} missing")
colors_xml = read(os.path.join(MAIN, "res", "values", "colors.xml"))
defined_colors = set(re.findall(r'<color name="(\w+)"', colors_xml))
for ref in set(re.findall(r'@color/(\w+)', manifest)):
    if ref not in defined_colors:
        add("ERROR", f"@color/{ref} missing")
if not os.path.exists(os.path.join(MAIN, "res", "mipmap-anydpi-v26", "ic_launcher.xml")):
    add("ERROR", "mipmap ic_launcher.xml missing")

tracks = json.load(open(os.path.join(ASSETS, "demo", "tracks.json"), encoding="utf-8"))
instruments = json.load(open(os.path.join(ASSETS, "demo", "instruments.json"), encoding="utf-8"))

TRACK_FIELDS = {
    "id": int, "titleZh": str, "titleMandarin": str, "titlePinyin": str,
    "type": str, "artist": str, "album": str, "dialect": str, "region": str,
    "audioPath": str, "durationMs": int, "description": str,
}
TRACK_TYPES = {"nanyin_zhi", "nanyin_pu", "nanyin_qu", "pop", "oldie", "opera", "folk"}
LYRIC_FIELDS = {"startMs": int, "endMs": int, "hanzi": str, "pinyin": str, "mandarin": str}
track_ids = set()

for t in tracks:
    tid = t.get("id")
    track_ids.add(tid)
    for k, typ in TRACK_FIELDS.items():
        if k not in t:
            add("ERROR", f"track {tid}: missing field '{k}'")
        elif not isinstance(t[k], typ):
            add("ERROR", f"track {tid}: field '{k}' type {type(t[k]).__name__} != {typ.__name__}")
    for k in ("guanmen", "gunmen", "liaopai"):
        if k in t and t[k] is not None and not isinstance(t[k], str):
            add("ERROR", f"track {tid}: '{k}' must be string or null")
    if t.get("type") not in TRACK_TYPES:
        add("ERROR", f"track {tid}: unknown type '{t.get('type')}'")
    audio_rel = t.get("audioPath", "").replace("asset:///", "")
    audio_path = os.path.join(ASSETS, audio_rel)
    if not os.path.exists(audio_path):
        add("ERROR", f"track {tid}: audio file missing {audio_rel}")
    else:
        if audio_path.endswith(".wav"):
            with wave.open(audio_path, "rb") as w:
                real_ms = int(w.getnframes() / w.getframerate() * 1000)
        else:
            out = subprocess.run(
                ["ffprobe", "-v", "error", "-show_entries", "format=duration",
                 "-of", "csv=p=0", audio_path],
                capture_output=True, text=True, check=True,
            )
            real_ms = int(float(out.stdout.strip()) * 1000)
        if abs(real_ms - t.get("durationMs", 0)) > 1200:
            add("ERROR", f"track {tid}: durationMs {t.get('durationMs')} vs real {real_ms}ms")
        else:
            print(f"OK track {tid} audio {audio_rel} real={real_ms}ms")
    for i, ln in enumerate(t.get("lyrics", [])):
        for k, typ in LYRIC_FIELDS.items():
            if k not in ln:
                add("ERROR", f"track {tid} lyric#{i}: missing '{k}'")
            elif not isinstance(ln[k], typ):
                add("ERROR", f"track {tid} lyric#{i}: '{k}' type wrong")
        if "startMs" in ln and "endMs" in ln and ln["startMs"] >= ln["endMs"]:
            add("ERROR", f"track {tid} lyric#{i}: startMs >= endMs")
        if "endMs" in ln and ln["endMs"] > t.get("durationMs", 0) + 500:
            add("ERROR", f"track {tid} lyric#{i}: endMs beyond duration")

INSTRUMENT_FIELDS = {"id": int, "name": str, "groupName": str, "intro": str}
for ins in instruments:
    for k, typ in INSTRUMENT_FIELDS.items():
        if k not in ins:
            add("ERROR", f"instrument {ins.get('id')}: missing '{k}'")
        elif not isinstance(ins[k], typ):
            add("ERROR", f"instrument {ins.get('id')}: '{k}' type wrong")
    dtid = ins.get("demoTrackId")
    if dtid is not None and dtid not in track_ids:
        add("ERROR", f"instrument {ins.get('id')}: demoTrackId {dtid} not in tracks")

SYMBOLS = [
    "fillMaxWidth", "fillMaxSize", "padding", "height", "width", "size",
    "clip", "clickable", "background", "verticalScroll", "rememberScrollState",
    "Arrangement", "RoundedCornerShape", "FontWeight", "TextOverflow",
    "stringResource", "collectAsStateWithLifecycle",
]
for kt in KOTLIN_FILES:
    text = read(kt)
    rel = os.path.relpath(kt, JAVA)
    imports = set(re.findall(r"^import\s+([\w.]+)", text, re.M))
    imported_names = {i.rsplit(".", 1)[-1] for i in imports}
    for sym in SYMBOLS:
        used_sym = re.search(r"\." + sym + r"\(|\b" + sym + r"\(", text)
        if used_sym and sym not in imported_names:
            add("WARN", f"{rel}: uses '{sym}' but no matching import")

refs = {
    "HomeScreen": "ui/screens/HomeScreen.kt", "LibraryScreen": "ui/screens/LibraryScreen.kt",
    "AcademyScreen": "ui/screens/AcademyScreen.kt", "MineScreen": "ui/screens/MineScreen.kt",
    "PlayerScreen": "ui/screens/PlayerScreen.kt", "MiniPlayerBar": "ui/components/Common.kt",
    "LyricsPane": "ui/components/LyricsPane.kt", "CoverPlaceholder": "ui/components/Common.kt",
    "TrackRow": "ui/components/Common.kt", "SectionHeader": "ui/components/Common.kt",
    "CitonSongTheme": "ui/theme/Theme.kt", "PlayerViewModel": "ui/PlayerViewModel.kt",
    "PlaybackService": "media/PlaybackService.kt", "PlayerConnection": "media/PlayerConnection.kt",
    "DemoRepository": "data/DemoRepository.kt", "UserPrefs": "data/UserPrefs.kt",
}
for sym, rel in refs.items():
    found = any(rel in f.replace("\\", "/") for f in KOTLIN_FILES) and any(
        re.search(r"\bfun\s+" + sym + r"\b|\bclass\s+" + sym + r"\b", read(f))
        for f in KOTLIN_FILES if rel in f.replace("\\", "/")
    )
    if not found:
        add("ERROR", f"referenced symbol '{sym}' not found in {rel}")

err = sum(1 for lv, _ in issues if lv == "ERROR")
warn = sum(1 for lv, _ in issues if lv == "WARN")
print(f"\nSMOKE RESULT: {err} errors, {warn} warnings, {len(issues)} issues total")
sys.exit(0)