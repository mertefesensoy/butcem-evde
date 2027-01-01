# Throw-away. Measures every picture once, with the function of tab-labels.py, and keeps the whole first picture of
# each app and every unreadable one; of the others only the bar.
import importlib.util, re, sys
from collections import defaultdict
from pathlib import Path
from PIL import Image
spec = importlib.util.spec_from_file_location("labels", Path(__file__).with_name("tab-labels.py"))
labels = importlib.util.module_from_spec(spec); spec.loader.exec_module(labels)
out = Path(sys.argv[1]); results = out / "results.txt"
whole = {p.name.split("-")[1] for p in out.glob("whole-*.png")}
for path in sorted(out.glob("[0-9]*.png")):
    number, app, busy = path.stem.split("-")
    ratio, text, ground = labels.measure(path, 3, "small")
    line = f"{number} {app} {busy} {ratio:.2f} {text} {ground}"
    print(line)
    with results.open("a") as f: f.write(line + "\n")
    picture = Image.open(path).convert("RGB")
    if ratio < labels.LEAST or app not in whole:
        whole.add(app); picture.save(out / f"whole-{app}-{number}-{busy}.png")
    picture.crop((0, picture.height * 84 // 100, picture.width, picture.height)).save(out / f"bar-{app}-{number}-{busy}.png")
    path.unlink()
count = defaultdict(list)
for line in results.read_text().splitlines():
    part = line.split()
    count[part[1], part[2]].append(None if part[3] == "no-picture" else float(part[3]))
text = ""
for (app, busy), values in sorted(count.items()):
    good = [v for v in values if v is not None]
    text += f"{app} {busy}: {len(good)} measured, {sum(v < labels.LEAST for v in good)} below {labels.LEAST}, least {min(good, default=0):.2f}, most {max(good, default=0):.2f}, {len(values) - len(good)} without a picture\n"
(out / "summary.txt").write_text(text); print(text)
