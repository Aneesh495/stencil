"""Exact deterministic native ActionScript source kit with relocated verification."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import zipfile

MAPPING = {
    "src/stencil/core/MathUtil.as": "stencil/core/MathUtil.as",
    "src/stencil/core/ICloneable.as": "stencil/core/ICloneable.as",
    "src/stencil/core/ISerializable.as": "stencil/core/ISerializable.as",
    "src/stencil/geom/Point2D.as": "stencil/geom/Point2D.as",
    "src/stencil/geom/Rect2D.as": "stencil/geom/Rect2D.as",
    "src/stencil/geom/Vector2D.as": "stencil/geom/Vector2D.as",
    "src/stencil/geom/Bezier2D.as": "stencil/geom/Bezier2D.as",
    "test/BezierChordRegression.as": "BezierChordRegression.as",
    "test/BezierBoundsRegression.as": "BezierBoundsRegression.as",
    "test/BezierStudy.as": "BezierStudy.as",
    "tools/verify_bezier_study.py": "verify.py",
    "tools/package_bezier_study.py": "package.py"
}
HERE = Path(__file__).resolve()
REPO = HERE.parent.parent if HERE.parent.name == "tools" else None
ROOT = REPO if REPO is not None else HERE.parent


def payloads():
    files={}
    manifest={}
    for src,dest in sorted(MAPPING.items()):
        data=(ROOT/(src if REPO is not None else dest)).read_bytes()
        digest=hashlib.sha1(f"blob {len(data)}\0".encode()+data).hexdigest()
        if REPO is not None:
            line=subprocess.check_output(["git","ls-files","--stage","--",src],cwd=ROOT,text=True).strip()
            mode,expected,stage=line.split("\t")[0].split()
            if mode!="100644" or stage!="0" or expected!=digest:
                raise ValueError(f"not an exact tracked source blob: {src}")
        files[dest]=data
        manifest[dest]={"source":src,"git_blob":digest,"sha256":hashlib.sha256(data).hexdigest()}
    files["SOURCE-MANIFEST.json"]=(json.dumps(manifest,sort_keys=True,indent=2)+"\n").encode()
    return files


def main():
    with zipfile.ZipFile(sys.argv[1],"x",compression=zipfile.ZIP_STORED) as out:
        for name,data in sorted(payloads().items()):
            info=zipfile.ZipInfo(name,(1980,1,1,0,0,0))
            info.create_system=3
            info.external_attr=0o100644 << 16
            out.writestr(info,data)
    print("Exact Bézier source kit:",len(MAPPING),"Git blobs")


if __name__=="__main__":
    main()
