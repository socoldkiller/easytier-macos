#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASELINE_TEMPLATE="$ROOT_DIR/.swiftlint-baseline.json"
TEMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/easytier-swiftlint.XXXXXX")"
RUNTIME_BASELINE="$TEMP_DIR/baseline.json"

cleanup() {
  rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

EASYTIER_LINT_ROOT="$ROOT_DIR" \
EASYTIER_LINT_BASELINE_TEMPLATE="$BASELINE_TEMPLATE" \
EASYTIER_LINT_RUNTIME_BASELINE="$RUNTIME_BASELINE" \
"${PYTHON_BIN:-python3}" <<'PY'
import copy
import json
import os
from pathlib import Path

placeholder = "file:///__EASYTIER_REPOSITORY_ROOT__"
template = json.loads(
    Path(os.environ["EASYTIER_LINT_BASELINE_TEMPLATE"]).read_text(encoding="utf-8")
)
root_uri = Path(os.environ["EASYTIER_LINT_ROOT"]).resolve().as_uri()
# SwiftLint 0.65.0 matches absolute file URLs, while 0.65.1 uses relative paths.
relative_entries = []
for entry in template:
    location = entry["violation"]["location"]
    file_uri = location["file"]
    if file_uri.startswith(placeholder):
        relative = copy.deepcopy(entry)
        relative["violation"]["location"]["file"] = file_uri.removeprefix(placeholder + "/")
        relative_entries.append(relative)
        location["file"] = root_uri + file_uri.removeprefix(placeholder)

if not relative_entries:
    raise SystemExit("SwiftLint baseline does not contain the repository root placeholder.")

Path(os.environ["EASYTIER_LINT_RUNTIME_BASELINE"]).write_text(
    json.dumps(template + relative_entries, separators=(",", ":")),
    encoding="utf-8",
)
PY

swiftlint lint \
  --strict \
  --config "$ROOT_DIR/.swiftlint.yml" \
  --baseline "$RUNTIME_BASELINE" \
  --working-directory "$ROOT_DIR" \
  "$@"
