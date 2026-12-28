#!/bin/sh
# Build the signed apt repository served at https://gooseberryos.org/apt
# from the newest packages of the sibling repositories.
#
#   scripts/build-apt-repo.sh
#
# Takes the newest cocon .deb (../cocon/dist) and the newest Gooseberry
# .debs (../gooseberry-desktop/dist), all of one version, and the newest
# Openbox (../gooseberry-desktop/openbox/dist: patched, so with its source,
# as its licence, the GPL, asks), puts them in apt/pool, and writes apt/dists/trixie (Packages, Release, InRelease,
# Release.gpg). Older packages in the pool are removed: the repository
# holds one version of each package.
#
# Environment:
#   GNUPGHOME   keyring with the archive signing key
#               (default ../apt-signing, outside every git repository)
#   KEY         fingerprint of the signing key (default: $GNUPGHOME/FINGERPRINT)
#
# Needs: apt-ftparchive (apt-utils), gpg.
set -eu
cd "$(dirname "$0")/.."
TOP="$(cd .. && pwd)"
export GNUPGHOME="${GNUPGHOME:-$TOP/apt-signing}"
KEY="${KEY:-$(cat "$GNUPGHOME/FINGERPRINT")}"
SUITE=trixie
REPO=apt

cocon=$(ls -t "$TOP"/cocon/dist/cocon_*_amd64.deb | head -1)
gbver=$(ls -t "$TOP"/gooseberry-desktop/dist/gooseberry-settings_*_all.deb | head -1 \
	| sed 's/.*gooseberry-settings_\(.*\)_all.deb/\1/')

OB="$TOP/gooseberry-desktop/openbox/dist"
obver=$(ls -t "$OB"/openbox_*_amd64.deb | head -1 | sed 's/.*openbox_\(.*\)_amd64.deb/\1/')
for f in "$OB/openbox_$obver.dsc" "$OB/openbox_$obver.debian.tar.xz" "$OB/openbox_${obver%%-*}.orig.tar.gz" \
	"$OB/libobrender32v5_${obver}_amd64.deb" "$OB/libobt2v5_${obver}_amd64.deb"; do
	[ -f "$f" ] || { echo "Missing $f (run gooseberry-desktop/openbox/build.sh)"; exit 2; }
done

rm -rf "$REPO/pool" "$REPO/dists"
mkdir -p "$REPO/pool/main/c/cocon" "$REPO/pool/main/g/gooseberry-desktop" \
	"$REPO/pool/main/o/openbox" "$REPO/dists/$SUITE/main/binary-amd64" "$REPO/dists/$SUITE/main/source"
cp "$cocon" "$REPO/pool/main/c/cocon/"
for p in gooseberry-desktop gooseberry-base gooseberry-archive-keyring gooseberry-settings \
	gooseberry-theme gooseberry-boot gooseberry-welcome; do
	cp "$TOP/gooseberry-desktop/dist/${p}_${gbver}_all.deb" "$REPO/pool/main/g/gooseberry-desktop/"
done
for p in openbox libobrender32v5 libobt2v5; do
	cp "$OB/${p}_${obver}_amd64.deb" "$REPO/pool/main/o/openbox/"
done
cp "$OB/openbox_$obver.dsc" "$OB/openbox_$obver.debian.tar.xz" "$OB/openbox_${obver%%-*}.orig.tar.gz" \
	"$REPO/pool/main/o/openbox/"

cd "$REPO"
apt-ftparchive packages pool > "dists/$SUITE/main/binary-amd64/Packages"
gzip -9nkf "dists/$SUITE/main/binary-amd64/Packages"
xz -kf "dists/$SUITE/main/binary-amd64/Packages"
apt-ftparchive sources pool > "dists/$SUITE/main/source/Sources"
gzip -9nkf "dists/$SUITE/main/source/Sources"
xz -kf "dists/$SUITE/main/source/Sources"
apt-ftparchive \
	-o APT::FTPArchive::Release::Origin="Gooseberry OS" \
	-o APT::FTPArchive::Release::Label="Gooseberry OS" \
	-o APT::FTPArchive::Release::Suite="$SUITE" \
	-o APT::FTPArchive::Release::Codename="$SUITE" \
	-o APT::FTPArchive::Release::Architectures="amd64" \
	-o APT::FTPArchive::Release::Components="main" \
	-o APT::FTPArchive::Release::Description="Gooseberry OS desktop packages for Debian 13" \
	release "dists/$SUITE" > Release.tmp
mv Release.tmp "dists/$SUITE/Release"
gpg --batch --yes -u "$KEY" --clearsign -o "dists/$SUITE/InRelease" "dists/$SUITE/Release"
gpg --batch --yes -u "$KEY" -abs -o "dists/$SUITE/Release.gpg" "dists/$SUITE/Release"
gpg --armor --export "$KEY" > gooseberry-archive-keyring.asc

echo "apt repository ($SUITE):"
find pool -name '*.deb' | sort
