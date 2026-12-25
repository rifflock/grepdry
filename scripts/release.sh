#!/bin/sh
# Builds grepdry for each supported platform into dist/, with a SHA-256 checksum file.
# Usage: scripts/release.sh v0.1.1
# The release workflow runs it on a tag; you can run it locally to check the archives.
set -eu

version=${1:?usage: scripts/release.sh <version, such as v0.1.1>}
case $version in
v[0-9]*) ;;
*) echo "version must look like v1.2.3, not $version" >&2; exit 2 ;;
esac

cd "$(dirname "$0")/.."
rm -rf dist
mkdir -p dist

# Windows is left out until CI tests it.
for target in linux/amd64 linux/arm64 darwin/amd64 darwin/arm64; do
	os=${target%/*}
	arch=${target#*/}
	name=grepdry_${version#v}_${os}_${arch}
	stage=dist/$name
	mkdir -p "$stage"
	CGO_ENABLED=0 GOOS=$os GOARCH=$arch go build -trimpath \
		-ldflags "-s -w -X main.version=$version" -o "$stage/grepdry" .
	cp LICENSE THIRD_PARTY_LICENSES README.md "$stage/"
	tar -C dist -czf "dist/$name.tar.gz" "$name"
	rm -rf "$stage"
done

cd dist
if command -v sha256sum >/dev/null; then
	sha256sum grepdry_* >checksums.txt
else
	shasum -a 256 grepdry_* >checksums.txt
fi
cat checksums.txt
