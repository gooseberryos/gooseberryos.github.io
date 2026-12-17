#!/bin/sh
# Build the signed apt repository served at https://gooseberryos.github.io/apt
# from the newest packages of the sibling repositories.
#
#   scripts/build-apt-repo.sh
#
# Takes the newest cocon .deb (../cocon/dist) and the newest Gooseberry
# .debs (../gooseberry-desktop/dist), all of one version, puts them in
# apt/pool, and writes apt/dists/trixie (Packages, Release, InRelease,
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

rm -rf "$REPO/pool" "$REPO/dists"
mkdir -p "$REPO/pool/main/c/cocon" "$REPO/pool/main/g/gooseberry-desktop" \
	"$REPO/dists/$SUITE/main/binary-amd64"
cp "$cocon" "$REPO/pool/main/c/cocon/"
for p in gooseberry-desktop gooseberry-base gooseberry-archive-keyring gooseberry-settings \
	gooseberry-theme gooseberry-boot gooseberry-welcome; do
	cp "$TOP/gooseberry-desktop/dist/${p}_${gbver}_all.deb" "$REPO/pool/main/g/gooseberry-desktop/"
done

cd "$REPO"
apt-ftparchive packages pool > "dists/$SUITE/main/binary-amd64/Packages"
gzip -9nkf "dists/$SUITE/main/binary-amd64/Packages"
xz -kf "dists/$SUITE/main/binary-amd64/Packages"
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
