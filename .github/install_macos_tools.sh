#!/bin/bash
# Build the autotools tools and install Mono/NuGet directly on macOS, without
# Homebrew.
set -euo pipefail

prefix="${RUNNER_TEMP}/macos-tools"
src_dir="${RUNNER_TEMP}/macos-tools-src"
jobs="$(sysctl -n hw.ncpu)"
mkdir -p "$prefix/bin" "$src_dir"
export PATH="${prefix}/bin:${PATH}"

fetch_extract() {
    local url="$1"
    local archive="${src_dir}/${url##*/}"
    curl -fsSL --retry 3 --retry-delay 5 -o "$archive" "$url"
    tar -xf "$archive" -C "$src_dir"
}

build_install() {
    local name="$1"
    local url="$2"
    shift 2
    fetch_extract "$url"
    (
        cd "${src_dir}/${name}"
        ./configure --prefix="$prefix" "$@"
        make -j"$jobs"
        make install
    )
}

build_install m4-1.4.21 https://ftp.gnu.org/gnu/m4/m4-1.4.21.tar.xz
build_install autoconf-2.73 https://ftp.gnu.org/gnu/autoconf/autoconf-2.73.tar.xz
build_install automake-1.20 https://ftp.gnu.org/gnu/automake/automake-1.20.tar.xz
build_install libtool-2.6.2 https://ftp.gnu.org/gnu/libtool/libtool-2.6.2.tar.xz
build_install autoconf-archive-2026.11.11 \
    https://ftp.gnu.org/gnu/autoconf-archive/autoconf-archive-2026.11.11.tar.xz
build_install pkgconf-3.0.11 \
    https://distfiles.ariadne.space/pkgconf/pkgconf-3.0.11.tar.xz \
    "--with-pkg-config-dir=${prefix}/lib/pkgconfig:${prefix}/share/pkgconfig:/usr/local/lib/pkgconfig:/usr/lib/pkgconfig" \
    "--with-system-includedir=$(xcrun --show-sdk-path)/usr/include" \
    --with-system-libdir=/usr/lib
ln -sf pkgconf "${prefix}/bin/pkg-config"

if [ "$(uname -m)" = "x86_64" ]; then
    build_install nasm-3.02 https://www.nasm.us/pub/nasm/releasebuilds/3.02/nasm-3.02.tar.xz
fi

nuget_url=https://dist.nuget.org/win-x86-commandline/v8.0.0/nuget.exe
nuget_sha512=a3bbf60759b67962c9e0bb331fb173943d844fcde9abb36f990c7cfa746db7e613ea94b5fe8c6f0a547e55ba97928c523e3abe09930ed069356c4457149c7a32
curl -fsSL --retry 3 --retry-delay 5 -o "${prefix}/bin/nuget" "$nuget_url"
printf '%s  %s\n' "$nuget_sha512" "${prefix}/bin/nuget" | shasum -a 512 -c -
chmod 0755 "${prefix}/bin/nuget"

mono_pkg="${src_dir}/mono.pkg"
mono_url=https://download.mono-project.com/archive/6.12.0/macos-10-universal/MonoFramework-MDK-6.12.0.206.macos10.xamarin.universal.pkg
curl -fsSL --retry 3 --retry-delay 5 -o "$mono_pkg" "$mono_url"
sudo installer -pkg "$mono_pkg" -target /

mono_bin=/Library/Frameworks/Mono.framework/Versions/Current/bin/mono
if [ "$(uname -m)" = "arm64" ]; then
    /usr/bin/arch -x86_64 "$mono_bin" --version
    /usr/bin/arch -x86_64 "$mono_bin" "${prefix}/bin/nuget" help -ForceEnglishOutput >/dev/null
else
    "$mono_bin" --version
    "$mono_bin" "${prefix}/bin/nuget" help -ForceEnglishOutput >/dev/null
fi
ln -sf "$mono_bin" "${prefix}/bin/mono"

echo "${prefix}/bin" >> "${GITHUB_PATH}"
echo "ACLOCAL_PATH=${prefix}/share/aclocal${ACLOCAL_PATH:+:${ACLOCAL_PATH}}" >> "${GITHUB_ENV}"
