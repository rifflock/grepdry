#!/bin/sh
# Installs a prebuilt grepdry on Linux or macOS. You don't need Go.
#
#   curl -fsSL https://raw.githubusercontent.com/rifflock/grepdry/main/install.sh | sh
#   curl -fsSL https://raw.githubusercontent.com/rifflock/grepdry/main/install.sh | sh -s -- v0.1.1
#
# With no version, it installs the latest release. It installs into ~/.local/bin, or into
# GREPDRY_INSTALL_DIR if you set it, and checks the download against the release's checksums.
set -eu

repo=https://github.com/rifflock/grepdry
version=${1:-latest}
dir=${GREPDRY_INSTALL_DIR:-$HOME/.local/bin}
base=${GREPDRY_DOWNLOAD_URL:-$repo/releases/download}

fail() {
	echo "grepdry install: $*" >&2
	exit 1
}

case $(uname -s) in
Linux) os=linux ;;
Darwin) os=darwin ;;
*) fail "no prebuilt grepdry for $(uname -s). With Go installed: go install github.com/rifflock/grepdry@latest" ;;
esac
case $(uname -m) in
x86_64 | amd64) arch=amd64 ;;
arm64 | aarch64) arch=arm64 ;;
*) fail "no prebuilt grepdry for $(uname -m). With Go installed: go install github.com/rifflock/grepdry@latest" ;;
esac
command -v curl >/dev/null || fail "curl is needed"

if [ "$version" = latest ]; then
	# The latest release's page redirects to its tag, which avoids GitHub's API rate limit.
	url=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$repo/releases/latest") ||
		fail "couldn't find the latest release at $repo/releases"
	version=${url##*/}
fi
case $version in
v[0-9]*) ;;
*) fail "no release named '$version'. Releases look like v0.1.1: see $repo/releases" ;;
esac

name=grepdry_${version#v}_${os}_${arch}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/$name.tar.gz" "$base/$version/$name.tar.gz" ||
	fail "couldn't download $name.tar.gz for $version (releases before v0.1.1 have none). See $repo/releases"
curl -fsSL -o "$tmp/checksums.txt" "$base/$version/checksums.txt" ||
	fail "couldn't download checksums.txt for $version"

want=$(awk -v f="$name.tar.gz" '$2 == f { print $1 }' "$tmp/checksums.txt")
if command -v sha256sum >/dev/null; then
	got=$(sha256sum "$tmp/$name.tar.gz" | awk '{ print $1 }')
else
	got=$(shasum -a 256 "$tmp/$name.tar.gz" | awk '{ print $1 }')
fi
[ -n "$want" ] && [ "$want" = "$got" ] || fail "$name.tar.gz doesn't match its checksum; nothing was installed"

tar -xzf "$tmp/$name.tar.gz" -C "$tmp"
mkdir -p "$dir"
mv -f "$tmp/$name/grepdry" "$dir/grepdry"
chmod +x "$dir/grepdry"
echo "Installed grepdry $version in $dir"

# In GitHub Actions, later steps find it through GITHUB_PATH.
if [ -n "${GITHUB_PATH:-}" ]; then
	echo "$dir" >>"$GITHUB_PATH"
else
	case ":$PATH:" in
	*":$dir:"*) ;;
	*) echo "$dir is not on your PATH. Add it, for example: export PATH=\"$dir:\$PATH\"" ;;
	esac
fi
