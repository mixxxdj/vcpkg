#!/bin/bash
# Install the build tools and Mono via MacPorts on macOS, without Homebrew.
# NuGet is provided by vcpkg's tool cache.
set -euo pipefail

src_dir="${RUNNER_TEMP}/macos-tools-src"
mkdir -p "$src_dir"

# Install a pinned MacPorts base for the runner's macOS version.
macports_version=2.12.7
macos_major="$(sw_vers -productVersion | cut -d. -f1)"
case "$macos_major" in
    13) macports_release="13-Ventura"; macports_sha256="89c71950329c073e8be9e0ace89081b73d021a00deaa2b885ce0974ed06990fe" ;;
    14) macports_release="14-Sonoma"; macports_sha256="6e6e8a96f051035b34bf5e4c48f889370056f6139f05029dbc20bedfd1b65c4a" ;;
    15) macports_release="15-Sequoia"; macports_sha256="87b2e87ed7adc4aca947b42eb7ff991614cc0edfccb486237f2bbc75f28aae63" ;;
    26) macports_release="26-Tahoe"; macports_sha256="588f14ccd3c6199559a070a80e6cddd6871721a08cc434775bf54378fd667910" ;;
    27) macports_release="27-GoldenGate"; macports_sha256="e81cc182808a7c94f72a2121c7c7cabc9f135b88b9a88d477635f0912826da7e" ;;
    *)
        echo "Unsupported macOS major version for MacPorts: ${macos_major}" >&2
        exit 1
        ;;
esac
macports_pkg="MacPorts-${macports_version}-${macports_release}.pkg"
macports_url="https://github.com/macports/macports-base/releases/download/v${macports_version}/${macports_pkg}"
curl -fsSL --retry 3 --retry-delay 5 -o "${src_dir}/${macports_pkg}" "$macports_url"
printf '%s  %s\n' "$macports_sha256" "${src_dir}/${macports_pkg}" | shasum -a 256 -c -
sudo installer -pkg "${src_dir}/${macports_pkg}" -target /

# Fetch the ports tree and install the tools needed to build vcpkg ports.
sudo /opt/local/bin/port -q sync
macports_ports=(
    autoconf
    autoconf-archive
    automake
    libtool
    mono
    pkgconf
)
if [ "$(uname -m)" = "x86_64" ]; then
    macports_ports+=(nasm)
fi
sudo /opt/local/bin/port -q install "${macports_ports[@]}"

# MacPorts prefixes m4 and libtool with "g" to avoid shadowing the tools
# shipped with macOS. vcpkg expects the GNU tools under their plain names.
sudo ln -sf gm4 /opt/local/bin/m4
sudo ln -sf glibtool /opt/local/bin/libtool
sudo ln -sf glibtoolize /opt/local/bin/libtoolize

# Keep the MacPorts pkg-config from falling back to libraries installed
# under /opt/local (for example MacPorts build dependencies). vcpkg
# prepends its own directories via PKG_CONFIG_PATH.
echo "PKG_CONFIG_LIBDIR=/usr/local/lib/pkgconfig:/usr/lib/pkgconfig" >> "${GITHUB_ENV}"
echo "ACLOCAL_PATH=/opt/local/share/aclocal${ACLOCAL_PATH:+:${ACLOCAL_PATH}}" >> "${GITHUB_ENV}"
echo "/opt/local/bin" >> "${GITHUB_PATH}"

/opt/local/bin/mono --version
