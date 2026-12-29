#!/usr/bin/env bash
# Download the APKs of the latest GitHub releases of each source repository
# into the F-Droid repo directory.
#
# Usage: scripts/fetch.sh <repo-dir> <releases-per-source> <owner/name[@first-tag]>...
#
# Releases older than the first tag are skipped, and so are drafts and
# pre-releases. A source with no release yet is
# skipped with a notice, so a new app can be listed before its first release.
# Files are named <source>-<asset>, so two sources may use the same asset
# name; `fdroid update --rename-apks` then gives them F-Droid's own names.
set -euo pipefail

if (($# < 3)); then
    echo "usage: $0 <repo-dir> <releases-per-source> <owner/name[@first-tag]>..." >&2
    exit 2
fi

repo_dir="$1"
releases="$2"
shift 2

mkdir -p "$repo_dir"
download="$(mktemp -d)"
trap 'rm -rf "$download"' EXIT

for entry in "$@"; do
    source="${entry%%@*}"
    first=""
    [[ "$entry" == *@* ]] && first="${entry#*@}"
    tags="$(gh release list --repo "$source" --limit "$releases" \
        --exclude-drafts --exclude-pre-releases \
        --json tagName --jq '.[].tagName' </dev/null)"
    if [[ -z "$tags" ]]; then
        echo "::notice::$source has no release yet; nothing to list from it."
        continue
    fi
    while read -r tag; do
        if [[ -n "$first" && "$(printf '%s\n' "$first" "$tag" | sort -V | head -n 1)" != "$first" ]]; then
            echo "$source $tag is older than $first; skipped."
            continue
        fi
        apks="$(gh release view "$tag" --repo "$source" \
            --json assets --jq '[.assets[].name | select(endswith(".apk"))] | length' </dev/null)"
        if ((apks == 0)); then
            echo "::warning::$source $tag has no APK asset; skipped."
            continue
        fi
        dir="$download/${source//\//_}/$tag"
        mkdir -p "$dir"
        gh release download "$tag" --repo "$source" --pattern '*.apk' --dir "$dir" </dev/null
        for apk in "$dir"/*.apk; do
            name="${source##*/}-$(basename "$apk")"
            mv "$apk" "$repo_dir/$name"
            echo "$source $tag: $name"
        done
    done <<<"$tags"
done
