#!/usr/bin/env bash
# Check the repository that `fdroid update` made before it is published.
#
# Usage: scripts/check-index.sh <repo-dir>
#
# - The index is signed: entry.jar and index-v1.jar exist.
# - Every APK in the directory is in the index. fdroid update only warns and
#   leaves an APK out when its signer is not in AllowedAPKSigningKeys; here
#   that fails the run.
# - For each package, every Wear OS APK (one that requires the feature
#   android.hardware.type.watch) has a higher version code than every other
#   APK of that package. A client installs the highest compatible version, so
#   otherwise a watch would install the phone app.
set -euo pipefail

if (($# != 1)); then
    echo "usage: $0 <repo-dir>" >&2
    exit 2
fi

repo_dir="$1"
index="$repo_dir/index-v2.json"
failed=0

for file in "$index" "$repo_dir/entry.jar" "$repo_dir/index-v1.jar"; do
    if [[ ! -f "$file" ]]; then
        echo "::error::$file is missing; is the index signed?"
        failed=1
    fi
done
((failed == 0)) || exit 1

listed="$(jq -r '.packages[].versions[].file.name | ltrimstr("/")' "$index")"
shopt -s nullglob
for apk in "$repo_dir"/*.apk; do
    name="$(basename "$apk")"
    if ! grep -qxF "$name" <<<"$listed"; then
        echo "::error::$name is not in the index (a signer that is not allowed, or no metadata)."
        failed=1
    fi
done

overlaps="$(jq -r '
    .packages | to_entries[] | .key as $id
    | [.value.versions[].manifest
       | {code: .versionCode,
          watch: ((.features // []) | map(.name) | index("android.hardware.type.watch") != null)}]
    | ([.[] | select(.watch) | .code] | min) as $watch
    | ([.[] | select(.watch | not) | .code] | max) as $phone
    | select($watch != null and $phone != null and $watch <= $phone)
    | "\($id): watch version code \($watch) is not above phone version code \($phone)"
' "$index")"
if [[ -n "$overlaps" ]]; then
    while read -r line; do
        echo "::error::$line"
    done <<<"$overlaps"
    failed=1
fi

if ((failed == 0)); then
    jq -r '.packages | to_entries[] | "\(.key): \([.value.versions[].manifest.versionCode] | sort | map(tostring) | join(", "))"' "$index"
fi
exit "$failed"
