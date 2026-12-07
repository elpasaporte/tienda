# tienda: Spanish for "shop"

![El Pasaporte logo: a passport with a key on its cover](https://raw.githubusercontent.com/elpasaporte/.github/main/brand/logo.svg)

tienda is the [F-Droid](https://f-droid.org) repository of [elpasaporte](https://github.com/elpasaporte), the tools that bring one gopass password store to every device. It lists [pasaporte-android](https://github.com/elpasaporte/pasaporte-android) for the phone and [reloj](https://github.com/elpasaporte/reloj) for the Wear OS watch, so both update themselves through F-Droid, Droid-ify or Neo Store. GitHub Pages serves it; the landing page of the whole set is <https://elpasaporte.github.io/>.

The APKs are the signed releases of the two repositories, unchanged. tienda builds nothing: it downloads the release APKs, writes the F-Droid index and signs the index with its own key.

## Add the repository to a client

The address is:

```text
https://elpasaporte.github.io/tienda/repo
```

The fingerprint of the index signing key (SHA-256) is:

```text
48B021ABB0E3E68B1BC43AF187B93F02437CDFBFDA83EBA7995700FA8EE470D2
```

Check that the client shows the same value before you add the repository.

- **F-Droid**: open <https://elpasaporte.github.io/tienda/repo/> on the phone and tap the link, or scan its QR code; or in F-Droid open Settings, Repositories, the add button, and paste the address. The link and the QR code carry the fingerprint, so F-Droid checks the key at once.
- **Droid-ify and Neo Store**: open Repositories, the add button, and paste the address and the fingerprint.

The app is listed once, as "Pasaporte". On the phone it installs pasaporte-android, and on the watch it installs reloj (see below). Updates arrive as with any other F-Droid app.

On the watch, the client itself must be installed once by hand, for example with `adb install` over Wi-Fi debugging, because Wear OS has no simpler way to install an app from outside Google Play. Whether a client's phone-sized screens work well on a round watch has not been tried yet.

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
3. Runs `just build`, which downloads the index the site serves now (so each APK keeps the date it was first listed), downloads the APKs of the last 3 releases of each source repository with `gh release download` (`scripts/fetch.sh`; drafts, pre-releases and repositories with no release yet are skipped), runs `fdroid update --rename-apks`, and runs `scripts/check-index.sh`.
4. Deploys `_site/`, which holds `repo/` and a small `index.html` that sends visitors to it.

The app's name, description, categories and icon are in `fdroid/metadata/`, and the repository's name, description and icon in `fdroid/config.yml` and `fdroid/icon.png` (made from `fdroid/icon.svg`, the organisation's logo).

## Set it up

1. In the repository's Settings, Pages, set Source to "GitHub Actions".
2. Make the index signing key. `scripts/make-keystore.sh` (or `just keystore`) prints the steps and runs nothing: it makes a PKCS12 keystore with `keytool`, keeps it and its password in gopass under `android/tienda-fdroid` and `android/tienda-fdroid-p12-base64`, and sets the four secrets below from gopass. The key never enters this repository.
3. Put the fingerprint the script prints in the section above (done for the current key).
4. Run the `pages` workflow.

| Secret | Holds |
| --- | --- |
| `FDROID_KEYSTORE_BASE64` | the PKCS12 keystore, base64-encoded |
| `FDROID_KEYSTORE_PASS` | the keystore's password |
| `FDROID_KEY_PASS` | the key's password; the same as the keystore's for PKCS12 |
| `FDROID_KEY_ALIAS` | the key's alias, `tienda` |

Never replace the key: clients pin its fingerprint, and a new key means every phone and watch must remove the repository and add it again.

To publish a release at once instead of at the next daily run, a source repository's release workflow can send `gh api repos/elpasaporte/tienda/dispatches -f event_type=release` with a token that may write to tienda's contents.

## Development

You need [just](https://just.systems/), Python 3, `jq`, `shellcheck`, pnpm (for markdownlint) and actionlint (else Go runs it). `just build` also needs the GitHub CLI, a JDK and the Android SDK's build-tools for `apksigner`, and the `FDROID_*` environment of the table above, with `FDROID_KEYSTORE` the path of a keystore file; a throwaway keystore is enough to try it.

```bash
just setup   # fdroidserver into .venv
just ci      # shellcheck, actionlint, markdownlint, fdroid lint, the tests
just fmt     # rewrite the metadata in fdroidserver's format
just build   # download, index, sign and check into _site/
```

## License

[MIT](LICENSE). The APKs keep their own licenses: pasaporte-android is GPL-3.0, reloj is MIT.
