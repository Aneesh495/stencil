"""Publish independently checked ActionScript geometry without recomputing it in the browser."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys

from verify_bezier_study import CURVES, TOLS, verify

site = Path(sys.argv[1])
raw_path = site / "bezier-receipt.txt"
raw = raw_path.read_text()
cases, samples, vertices = verify(raw)
records = {}
for line in raw.splitlines():
    fields = line.split("|")
    key = f"{int(fields[1])}/{float(fields[2]):g}"
    if fields[0] == "BEZIER":
        records[key] = {"segments": int(fields[3]), "deviation": float(fields[4]),
                        "lower": float(fields[5]), "upper": float(fields[6]),
                        "lengthSegments": int(fields[7]), "points": [], "rows": [line]}
    else:
        records[key]["points"].append([float(fields[4]), float(fields[5])])
        records[key]["rows"].append(line)
for row in records.values():
    row["receipt"] = "\n".join(row.pop("rows"))
labels = ["Straight quadratic", "Collinear overshoot", "Closed cubic", "Translated cubic"]
archive = (site / "bezier-source.zip").read_bytes()
payload = {"source": subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip(),
           "cases": [{"name": label, "controls": controls} for label, controls in zip(labels, CURVES)],
           "tolerances": TOLS, "records": records,
           "evidence": {"cases": cases, "samples": samples, "vertices": vertices,
                        "sourceBytes": len(archive), "sourceSha256": hashlib.sha256(archive).hexdigest()}}
(site / "native-bezier.json").write_text(json.dumps(payload, separators=(",", ":")) + "\n")
print(f"Native capture: {cases} verified fixtures, {samples} independent samples, {vertices} native vertices")
