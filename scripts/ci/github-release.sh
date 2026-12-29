#!/bin/bash
# Note: This code is purely AI-generated.
# Minimal GitHub Releases API helper for direct or chunked assets on hosted runners.

set -euo pipefail
# shellcheck source=../build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/../build/common.sh"

REMOTE="${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is required}"
TOKEN="${GH_TOKEN:?GH_TOKEN is required}"
API="https://api.github.com/repos/$REMOTE"
AUTH=(-H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28")
AUTH_BIN=(-H "Authorization: Bearer $TOKEN" -H "X-GitHub-Api-Version: 2022-11-28")
require_cmd curl python3

release_json() {
  curl -sS "${AUTH[@]}" "$API/releases?per_page=100" \
    | python3 -c '
import json, sys
tag = sys.argv[1]
releases = [r for r in json.load(sys.stdin) if r.get("tag_name") == tag]
releases.sort(key=lambda r: r.get("created_at", ""), reverse=True)
print(json.dumps(releases[0]) if releases else "{}")
' "$1"
}

release_field() {
  python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get(sys.argv[1], ""))' "$1"
}

ensure_release() {
  local tag="$1" title="$2" body id payload
  body="$(release_json "$tag")"
  id="$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("id",""))' <<<"$body")"
  if [[ -n "$id" ]]; then
    printf '%s\n' "$id"
    return 0
  fi
  payload="$(python3 - "$tag" "$title" <<'PY'
import json, sys
print(json.dumps({"tag_name": sys.argv[1], "name": sys.argv[2], "draft": True,
                  "body": "Automated unsigned artifact build (direct or chunked). Signing is local-only."}))
PY
)"
  id="$(curl -fsS -X POST "${AUTH[@]}" -H "Content-Type: application/json" \
    -d "$payload" "$API/releases" | release_field id)"
  [[ -n "$id" ]] || die "could not create release $tag"
  printf '%s\n' "$id"
}

upload_asset_to() {
  local release_id="$1" tag="$2" file="$3" name encoded existing_id
  require_file "$file"
  name="$(basename "$file")"
  encoded="$(python3 -c 'import sys,urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$name")"
  existing_id="$(curl -sS "${AUTH[@]}" "$API/releases/$release_id" | python3 -c '
import json, sys
d = json.load(sys.stdin)
for a in d.get("assets", []):
    if a["name"] == sys.argv[1]:
        print(a["id"]); break
' "$name")"
  if [[ -n "$existing_id" ]]; then
    curl -fsS -X DELETE "${AUTH[@]}" "$API/releases/assets/$existing_id" >/dev/null
  fi
  curl -fsS -X POST "${AUTH[@]}" \
    -H "Content-Type: application/octet-stream" \
    --upload-file "$file" \
    "https://uploads.github.com/repos/$REMOTE/releases/$release_id/assets?name=$encoded" >/dev/null
  log "uploaded $name to release $tag"
}

download_release() {
  local tag="$1" dir="$2"
  shift 2
  local -a patterns=("$@")
  mkdir -p "$dir"
  release_json "$tag" > "$dir/.release.json"
  python3 - "$dir/.release.json" "${patterns[@]}" <<'PY' | while IFS=$'\t' read -r name url; do
import fnmatch, json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    d = json.load(fh)
if "id" not in d:
    raise SystemExit("release not found")
patterns = sys.argv[2:]
for a in d.get("assets", []):
    if not patterns or any(fnmatch.fnmatch(a["name"], p) for p in patterns):
        print(f'{a["name"]}\t{a["url"]}')
PY
    curl -fsSL "${AUTH_BIN[@]}" -H "Accept: application/octet-stream" -o "$dir/$name" "$url"
    log "downloaded $name"
  done
  rm -f "$dir/.release.json"
}

ACTION="${1:?usage: github-release.sh ensure|upload|download ...}"
shift
case "$ACTION" in
  ensure) [[ $# -ge 2 ]] || die "ensure <tag> <title>"; ensure_release "$1" "$2" >/dev/null ;;
  upload) [[ $# -ge 3 ]] || die "upload <tag> <title> <file>..."; tag="$1"; title="$2"; shift 2
          release_id="$(ensure_release "$tag" "$title")"
          for f in "$@"; do upload_asset_to "$release_id" "$tag" "$f"; done ;;
  download) [[ $# -ge 2 ]] || die "download <tag> <dir> [pattern...]"; download_release "$@" ;;
  *) die "unknown action: $ACTION" ;;
esac
