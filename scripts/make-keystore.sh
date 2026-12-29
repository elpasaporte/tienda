#!/usr/bin/env bash
# Print the steps that make tienda's index signing key. It runs nothing: read
# the steps and run them yourself, once. The key never enters this repository.
#
# The key signs the repository index (entry.jar, index-v1.jar), not the APKs,
# which keep the signature of their own release. Clients pin the key's
# fingerprint when the repository is added, so a new key means every phone and
# watch must remove and add the repository again: keep it, and replace it only
# if it leaked.
#
# keytool needs a real JDK. On macOS /usr/bin/keytool is a stub without one, so
# run the steps in one shell with a JDK first in PATH:
#   PATH=/opt/homebrew/opt/openjdk/bin:$PATH bash -euo pipefail -c "$(scripts/make-keystore.sh)"
set -euo pipefail

repo="${1:-elpasaporte/tienda}"
entry="android/tienda-fdroid"

cat <<EOF
# 1. A random password, kept in gopass. PKCS12 has one password for the store
#    and the key, so FDROID_KEYSTORE_PASS and FDROID_KEY_PASS are the same.
gopass generate $entry 32

# 2. The keystore, made in a temporary folder outside any repository.
dir="\$(mktemp -d)"
FDROID_KEYSTORE_PASS="\$(gopass show -o $entry)" \\
  keytool -genkeypair -keystore "\$dir/tienda.p12" -storetype PKCS12 \\
    -alias tienda -keyalg RSA -keysize 4096 -validity 10000 \\
    -dname "CN=elpasaporte tienda" -storepass:env FDROID_KEYSTORE_PASS

# 3. The keystore itself, base64-encoded, in gopass next to its password.
base64 < "\$dir/tienda.p12" | tr -d '\n' | gopass insert $entry-p12-base64

# 4. The repository fingerprint (SHA-256 of the certificate, upper-case hex),
#    for the README and for checking what clients show.
FDROID_KEYSTORE_PASS="\$(gopass show -o $entry)" \\
  keytool -list -v -keystore "\$dir/tienda.p12" -alias tienda \\
    -storepass:env FDROID_KEYSTORE_PASS \\
  | sed -n 's/^.*SHA256: //p' | tr -d ':'

# 5. The GitHub Actions secrets of $repo, from gopass through stdin.
gopass show -o $entry-p12-base64 | gh secret set FDROID_KEYSTORE_BASE64 --repo $repo
gopass show -o $entry | gh secret set FDROID_KEYSTORE_PASS --repo $repo
gopass show -o $entry | gh secret set FDROID_KEY_PASS --repo $repo
printf tienda | gh secret set FDROID_KEY_ALIAS --repo $repo

# 6. Remove the plain keystore.
rm -rf "\$dir"
EOF
