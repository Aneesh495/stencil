#!/usr/bin/env python3
"""Build the standalone finite isotonic AS3 source ZIP reproducibly."""
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo
import sys

HERE = Path(__file__).resolve()
if (HERE.parent / "stencil/study/IsotonicStudy.as").is_file():
    root = HERE.parent
    files = {
        "IsotonicRegression.as": root / "IsotonicRegression.as",
        "README.md": root / "README.md",
        "package.py": HERE,
        "stencil/study/IsotonicStudy.as": root / "stencil/study/IsotonicStudy.as",
    }
else:
    root = HERE.parents[1]
    files = {
        "IsotonicRegression.as": root / "test/IsotonicRegression.as",
        "README.md": root / "docs/finite-isotonic-study.md",
        "package.py": HERE,
        "stencil/study/IsotonicStudy.as": root / "src/stencil/study/IsotonicStudy.as",
    }

if len(sys.argv) != 2:
    raise SystemExit("usage: package.py OUTPUT.zip")
with ZipFile(sys.argv[1], "w", compression=ZIP_DEFLATED, compresslevel=9) as archive:
    for name, source in sorted(files.items()):
        info = ZipInfo(name, (1980, 1, 1, 0, 0, 0))
        info.create_system = 3
        info.external_attr = 0o100644 << 16
        info.compress_type = ZIP_DEFLATED
        archive.writestr(info, source.read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=9)
