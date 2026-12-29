# Design

How tienda lists two apps under one package, and how the index is built.

## One package name, two devices

reloj uses pasaporte-android's application id, `me.parham1995.passwords`, because the Wearable Data Layer only joins apps with the same application id and the same signing key. F-Droid indexes by application id: two APKs of one package can never be two apps. They are two versions of one app, and the client picks the version that suits the device:

1. A client installs the highest version code that is compatible with the device. F-Droid's client and Droid-ify both drop a version whose manifest requires a hardware feature the device lacks.
2. reloj requires `android.hardware.type.watch`, which a phone does not have. On the phone, every reloj APK is incompatible, and the highest compatible version is the newest pasaporte-android.
3. A watch could run pasaporte-android's APK too (minimum SDK 34, no feature it lacks). So every reloj version code must be above every pasaporte-android version code; then the watch always picks reloj.

pasaporte-android's version code is `major * 10000 + minor * 100 + patch` (0.3.0 is 300). reloj's must be the same number plus 1,000,000,000 (0.1.0 is 1000000100). That leaves pasaporte-android all of 0 to 999,999,999 and stays below Android's limit of 2,100,000,000.

`scripts/check-index.sh` checks this on every run, on the index that was just made: if a watch APK's version code is not above every phone APK's, the run fails and nothing is published. The same check fails the run when an APK is not in the index, which is what `fdroid update` does with an APK whose signer is not the pasaporte-android release key pinned in `AllowedAPKSigningKeys`.

There is no archive repository (`archive_older: 0`). F-Droid's archive keeps the highest version codes of a package in the main index, which would be the watch's, and would move every phone APK out of it.

## How it is built

The `pages` workflow runs every day, by hand, on a push to `main`, and on a `repository_dispatch` of type `release`. It:

1. Installs fdroidserver, at the version `requirements.txt` pins, into a virtual environment.
2. Restores the index signing key from the repository's secrets.
3. Runs `just build`, which downloads the index the site serves now (so each APK keeps the date it was first listed), downloads the APKs of the last 3 releases of each source repository with `gh release download` (`scripts/fetch.sh`; drafts, pre-releases, repositories with no release yet and releases older than the tag that the `justfile` names are skipped), runs `fdroid update --rename-apks`, and runs `scripts/check-index.sh`.
4. Deploys `_site/`, which holds `repo/` and a small `index.html` that sends visitors to it.

The app's name, description, categories and icon are in `fdroid/metadata/`, and the repository's name, description and icon in `fdroid/config.yml` and `fdroid/icon.png` (made from `fdroid/icon.svg`, the organisation's logo).
