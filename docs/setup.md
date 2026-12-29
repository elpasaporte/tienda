# Set it up

How to make the index signing key and the secrets of a new tienda. The current key exists, made on 2026-12-29 after the first one leaked; do not replace it.

1. In the repository's Settings, Pages, set Source to "GitHub Actions".
2. Make the index signing key. `scripts/make-keystore.sh` (or `just keystore`) prints the steps and runs nothing: it makes a PKCS12 keystore with `keytool`, keeps it and its password in gopass under `android/tienda-fdroid` and `android/tienda-fdroid-p12-base64`, and sets the four secrets below from gopass. The key never enters this repository.
3. Put the fingerprint the script prints in the README's [Add the repository to a client](../README.md#add-the-repository-to-a-client) section (done for the current key).
4. Run the `pages` workflow.

| Secret | Holds |
| --- | --- |
| `FDROID_KEYSTORE_BASE64` | the PKCS12 keystore, base64-encoded |
| `FDROID_KEYSTORE_PASS` | the keystore's password |
| `FDROID_KEY_PASS` | the key's password; the same as the keystore's for PKCS12 |
| `FDROID_KEY_ALIAS` | the key's alias, `tienda` |

Never replace the key unless it leaked: clients pin its fingerprint, and a new key means every phone and watch must remove the repository and add it again.

To publish a release at once instead of at the next daily run, a source repository's release workflow can send `gh api repos/elpasaporte/tienda/dispatches -f event_type=release` with a token that may write to tienda's contents.
