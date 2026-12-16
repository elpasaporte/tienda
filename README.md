# tienda: Spanish for "shop"

![El Pasaporte logo: a passport with a key on its cover](https://raw.githubusercontent.com/elpasaporte/.github/main/brand/logo.svg)

tienda is the [F-Droid](https://f-droid.org) repository of [elpasaporte](https://github.com/elpasaporte), the tools that bring one gopass password store to every device. It lists [pasaporte-android](https://github.com/elpasaporte/pasaporte-android) for the phone and [reloj](https://github.com/elpasaporte/reloj) for the Wear OS watch, so both update themselves through F-Droid, Droid-ify or Neo Store. GitHub Pages serves it; the landing page of the whole set is <https://elpasaporte.github.io/>.

The APKs are the signed releases of the two repositories, unchanged. tienda builds nothing: it downloads the release APKs, writes the F-Droid index and signs the index with its own key.

## Status

Live. Each daily run lists the last 3 releases of each app.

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

The app is listed once, as "Pasaporte". On the phone it installs pasaporte-android, and on the watch it installs reloj. Updates arrive as with any other F-Droid app. [docs/design.md](docs/design.md) explains why the two apps share one package.

On the watch, the client itself must be installed once by hand, for example with `adb install` over Wi-Fi debugging, because Wear OS has no simpler way to install an app from outside Google Play. Whether a client's phone-sized screens work well on a round watch has not been tried yet.

## Development

You need [just](https://just.systems/), Python 3, `jq`, `shellcheck`, pnpm (for markdownlint) and actionlint (else Go runs it). `just build` also needs the GitHub CLI, a JDK and the Android SDK's build-tools for `apksigner`, and the `FDROID_*` environment of [docs/setup.md](docs/setup.md), with `FDROID_KEYSTORE` the path of a keystore file; a throwaway keystore is enough to try it.

```bash
just setup   # fdroidserver into .venv
just ci      # shellcheck, actionlint, markdownlint, fdroid lint, the tests
just fmt     # rewrite the metadata in fdroidserver's format
just build   # download, index, sign and check into _site/
```

How the `pages` workflow builds the site is in [docs/design.md](docs/design.md). How to make the index key and the secrets is in [docs/setup.md](docs/setup.md).

## License

[MIT](LICENSE). The APKs keep their own licenses: pasaporte-android is GPL-3.0, reloj is MIT.
