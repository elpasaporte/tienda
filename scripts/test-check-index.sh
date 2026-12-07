#!/usr/bin/env bash
# Tests for check-index.sh, on hand-made index-v2.json files.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0

# make_repo <name> <versions JSON array>: a repo dir with a signed-looking
# index whose versions are {"code": N, "watch": bool}, and one APK per version.
make_repo() {
    local dir="$work/$1"
    mkdir -p "$dir"
    touch "$dir/entry.jar" "$dir/index-v1.jar"
    jq -n --argjson versions "$2" '{
        packages: {"me.example": {versions: ($versions | map({
            key: "h\(.code)\(.watch)",
            value: {
                file: {name: "/me.example_\(.code)_\(.watch).apk"},
                manifest: ({versionCode: .code}
                    + if .watch then {features: [{name: "android.hardware.type.watch"}]} else {} end)
            }
        }) | from_entries)}}
    }' >"$dir/index-v2.json"
    jq -r '.[] | "me.example_\(.code)_\(.watch).apk"' <<<"$2" | while read -r apk; do touch "$dir/$apk"; done
    echo "$dir"
}

expect() {
    local want="$1" name="$2" dir="$3"
    if "$here/check-index.sh" "$dir" >"$work/out" 2>&1; then got=pass; else got=fail; fi
    if [[ "$got" == "$want" ]]; then
        echo "ok: $name"
    else
        echo "FAIL: $name (wanted $want, got $got)"
        cat "$work/out"
        failures=$((failures + 1))
    fi
}

expect pass "phone only" \
    "$(make_repo phone '[{"code":201,"watch":false},{"code":300,"watch":false}]')"
expect pass "watch above phone" \
    "$(make_repo above '[{"code":300,"watch":false},{"code":1000000100,"watch":true}]')"
expect fail "watch below phone" \
    "$(make_repo below '[{"code":300,"watch":false},{"code":100,"watch":true}]')"
expect fail "watch equal to phone" \
    "$(make_repo equal '[{"code":300,"watch":false},{"code":300,"watch":true}]')"

dir="$(make_repo unlisted '[{"code":300,"watch":false}]')"
touch "$dir/stray.apk"
expect fail "an APK the index left out" "$dir"

dir="$(make_repo unsigned '[{"code":300,"watch":false}]')"
rm "$dir/entry.jar"
expect fail "no entry.jar" "$dir"

((failures == 0))
