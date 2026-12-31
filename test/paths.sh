#!/usr/bin/env bash
# The annotations name files from the workspace's root, whichever directory
# is checked and whichever fleetlint made the report. A stub prints a report
# with one finding at the root and one in the subproject web.
set -euo pipefail
cd "$(dirname "$0")/.."
check=$PWD/check.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/bin" "$work/ws/web" "$work/ws/plain" "$work/ws/sub/web"
git -C "$work/ws" init -q
git -C "$work/ws/sub" init -q
cat >"$work/bin/fleetlint" <<'STUB'
#!/usr/bin/env bash
printf '{"tool": {"version": "%s"}, "results": [
  {"status": "fail", "severity": "error", "rule": {"id": "r"}, "findings": [{"path": "a.yml", "line": 3, "message": "m"}]},
  {"status": "fail", "severity": "error", "scope": "web", "rule": {"id": "r"}, "findings": [{"path": "b.js", "message": "m"}]}]}' "$STUB_VERSION"
STUB
chmod +x "$work/bin/fleetlint"

# expect <fleetlint version> <path> <root finding's file> <subproject finding's file>
expect() {
  local got
  got=$(cd "$work/ws" && PATH="$work/bin:$PATH" STUB_VERSION=$1 RUNNER_TEMP=$work INPUT_PATH=$2 INPUT_GATE=false \
    INPUT_ANNOTATIONS=true INPUT_SUMMARY=false INPUT_SARIF_FILE="" "$check" | sed -n 's/^::error file=\([^,]*\),.*/\1/p' | paste -sd ' ' -)
  if [ "$got" != "$3 $4" ]; then
    echo "$1 with path $2: got $got, want $3 $4" >&2
    exit 1
  fi
}
expect v0.11.1 . a.yml web/b.js
expect v0.11.1 plain plain/a.yml plain/web/b.js
expect v0.9.0 ./plain/ plain/a.yml plain/web/b.js
expect v0.12.0 . a.yml web/b.js
expect v0.12.0 plain a.yml web/b.js
expect v0.12.0 ./web/ a.yml web/b.js
expect v1.0.0 sub sub/a.yml sub/web/b.js
expect v0.12.0 sub/web sub/a.yml sub/web/b.js
echo "annotations name the files from the workspace's root"
