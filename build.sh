set -euo pipefail

# The Pages repository rotates package filenames. Let pacman resolve the
# current Toolkit from its signed database and verify the package itself.
# This configuration and trust change are local to the disposable Arch CI container.
key=/cutefish-key.asc
fingerprint=DD1EA343BAFB854EF34E0C581E2775ADCC91BDEF
actual=$(gpg --batch --with-colons --show-keys "$key" |
  awk -F: '$1 == "pub" { pub = 1 } pub && $1 == "fpr" { print $10; pub = 0 }')
[[ "$actual" == "$fingerprint" ]] || { echo 'Unexpected Cutefish signing key' >&2; exit 1; }
pacman-key --init
pacman-key --add "$key"
pacman-key --lsign-key "$fingerprint"
cat >> /etc/pacman.conf <<'PACMAN'

[cutefish]
SigLevel = Required TrustedOnly
Server = https://repo-medusa.github.io/cutefish/$arch
PACMAN
pacman -Syu --noconfirm --needed cmake ninja gcc make pkgconf gettext git cutefish/cutefish-toolkit
read -r _ toolkit_version < <(pacman -Q cutefish-toolkit)
echo "Building with cutefish-toolkit $toolkit_version"

cmake -S /src -B /build -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
  -DCMAKE_INSTALL_PREFIX=/app -DCMAKE_INSTALL_LIBDIR=lib '-DCMAKE_INSTALL_RPATH=$ORIGIN/../lib'
cmake --build /build
cmake --install /build --prefix /payload --strip
install -Dm755 -t /payload/lib /usr/lib/libcutefish-toolkit{,-base}.so.1
install -Dm644 /src/LICENSE /payload/share/licenses/calculator/LICENSE
# Use the licence of the packaged revision, not the obsolete Toolkit pin.
[[ "$toolkit_version" =~ \.r([[:xdigit:]]{8,40})-[0-9.]+$ ]] || { echo "Missing source revision: $toolkit_version" >&2; exit 1; }
curl -fsSL "https://raw.githubusercontent.com/cutefishos/cutefish-toolkit/${BASH_REMATCH[1]}/LICENSE" \
  -o /payload/share/licenses/calculator/LICENSE.toolkit
ldd /payload/bin/cutefish-calculator
