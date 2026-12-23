set -euo pipefail

pacman -Syu --noconfirm --needed cmake ninja gcc make pkgconf gettext git
toolkit=cutefish-toolkit-1.0.raebcfd5b-1-x86_64.pkg.tar.zst
curl -fsSLO "https://repo-medusa.github.io/cutefish/x86_64/$toolkit"
echo "b4f8ba8fb6582a1d8b2f69b67cf706b5efa8cdd830894ef007a0a5a23fa8cd0b  $toolkit" | sha256sum -c -
pacman -U --noconfirm "./$toolkit"

cmake -S /src -B /build -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
  -DCMAKE_INSTALL_PREFIX=/app -DCMAKE_INSTALL_LIBDIR=lib '-DCMAKE_INSTALL_RPATH=$ORIGIN/../lib'
cmake --build /build
cmake --install /build --prefix /payload --strip
install -Dm755 -t /payload/lib /usr/lib/libcutefish-toolkit{,-base}.so.1
install -Dm644 /src/LICENSE /payload/share/licenses/calculator/LICENSE
curl -fsSL https://raw.githubusercontent.com/cutefishos/cutefish-toolkit/aebcfd5b9fe76701636ea0b0fa28da428fb426bd/LICENSE \
  -o /payload/share/licenses/calculator/LICENSE.toolkit
ldd /payload/bin/cutefish-calculator
