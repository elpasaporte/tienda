set shell := ["bash", "-euo", "pipefail", "-c"]

fdroid := justfile_directory() / ".venv/bin/fdroid"

# The GitHub repositories whose release APKs are listed, each from the first
# release signed with the key in AllowedAPKSigningKeys: the releases before it
# have the key that leaked in December 2026
sources := "elpasaporte/pasaporte-android@v0.5.3 elpasaporte/reloj@v0.1.2"

# The published repository, where the previous index is read from
repo_url := "https://elpasaporte.github.io/tienda/repo"

default:
    @just --list

# Install fdroidserver, at the version requirements.txt pins, into .venv
setup:
    python3 -m venv .venv
    .venv/bin/pip install --quiet --upgrade pip
    .venv/bin/pip install --quiet -r requirements.txt

# Every check CI runs
ci: lint test

# shellcheck, actionlint, markdownlint, fdroid lint and the canonical metadata format
lint:
    shellcheck scripts/*.sh
    {{ if `command -v actionlint || true` == "" { "go run github.com/rhysd/actionlint/cmd/actionlint@v1.7.12" } else { "actionlint" } }}
    pnpm dlx markdownlint-cli2@0.24.2
    cd fdroid && {{ fdroid }} lint
    cd fdroid && test -z "$({{ fdroid }} rewritemeta --list)" || { echo "run 'just fmt'" >&2; exit 1; }

# Rewrite the metadata in fdroidserver's canonical format
fmt:
    cd fdroid && {{ fdroid }} rewritemeta

# Tests of the scripts
test:
    scripts/test-check-index.sh

# Download the latest release APKs, make and sign the index, and check it (needs the FDROID_* environment)
build releases="3":
    rm -rf fdroid/repo fdroid/tmp _site
    mkdir -p fdroid/repo/icons
    cp fdroid/icon.png fdroid/repo/icons/icon.png
    # The previous index keeps each APK's "added" date from one run to the next.
    curl --fail --silent --show-error --location "{{ repo_url }}/index-v2.json" --output fdroid/repo/index-v2.json \
        || { rm -f fdroid/repo/index-v2.json; echo "no published index yet: every APK is new"; }
    scripts/fetch.sh fdroid/repo {{ releases }} {{ sources }}
    chmod 600 fdroid/config.yml
    cd fdroid && {{ fdroid }} update --rename-apks
    scripts/check-index.sh fdroid/repo
    mkdir -p _site
    cp site/index.html _site/
    cp -R fdroid/repo _site/repo

# Print the steps that make the index signing key (it runs nothing)
keystore:
    scripts/make-keystore.sh
