# CLAUDE.md

Guidance for Claude Code in this repository.

## What this is

The F-Droid repository of elpasaporte on GitHub Pages, built with fdroidserver from the signed release APKs of pasaporte-android and reloj. It builds no app. `docs/design.md` explains the design, above all why the phone and the watch share one package, and `docs/setup.md` how the index key and the secrets are made.

## Commands: always `just`

```bash
just setup   # fdroidserver, pinned in requirements.txt, into .venv
just ci      # shellcheck, actionlint, markdownlint, fdroid lint, tests: what CI runs
just fmt     # fdroid rewritemeta
just build   # download, fdroid update, check, into _site/ (needs the FDROID_* environment)
just keystore
```

fdroidserver runs in `fdroid/`: `config.yml`, `config/categories.yml`, `metadata/` and `icon.png` live there, and `repo/`, `tmp/` are made there and ignored.

## Rules that matter

- **One package, two devices.** reloj has pasaporte-android's application id. Every reloj version code must be above every pasaporte-android version code (reloj adds 1,000,000,000 to pasaporte-android's scheme); `scripts/check-index.sh` fails the run otherwise. Do not split them into two metadata files or rename an APK's package: F-Droid cannot list one package twice, and the Data Layer needs the same id.
- **No archive.** `archive_older` stays 0: the archive keeps the highest version codes, the watch's, and would hide the phone APKs. `scripts/fetch.sh` decides how many releases are listed.
- **Only the pasaporte-android release key.** `AllowedAPKSigningKeys` pins its certificate; `check-index.sh` turns the APK that `fdroid update` leaves out into a failure. Never add a debug key, nor the first release key (`98e552e7…`), which leaked: `sources` in the `justfile` names the first release of each app that has the current key.
- **The index key never enters the repository.** It comes from the `FDROID_*` secrets at run time; `config.yml` only names environment variables. `scripts/make-keystore.sh` prints the steps and runs nothing. Never rotate the key unless it leaked: clients pin its fingerprint, so every user must remove the repository and add it again. It was replaced once, on 2026-12-29, because the first key leaked. Until the secrets exist, the `pages` workflow skips the build with a warning, so the run stays green.
- **The previous index is read back** before `fdroid update`, only so each APK keeps its first "added" date. A missing one is not an error.
- **Metadata in fdroidserver's format.** CI fails when `fdroid rewritemeta` would change a file; run `just fmt`.
- **Public repository.** Never commit a keystore, a password, an APK, a store entry or a log from a real run.
