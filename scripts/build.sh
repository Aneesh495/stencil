#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

echo "=========================================================="
echo " Building and Verifying Stencil ActionScript 3 Modules"
echo "=========================================================="

"${PYTHON:-python3}" tooling/as3_parser.py src/ test/

echo ""
echo "Verification build succeeded."
