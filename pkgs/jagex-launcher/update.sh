#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl gnused nix
# Bumps package.nix to the release advertised by the launcher's
# electron-updater feed (same source as the update script in nixpkgs PR #547255).

set -euo pipefail

cd "$(dirname "$0")"

feedUrl="https://rs-launcher-updates.runescape.com/production/latest-linux.yml"
latestVersion=$(curl -fsSL "$feedUrl" | sed -n 's/^version: *//p')

if [[ -z "$latestVersion" ]]; then
  echo "Could not parse the latest version from $feedUrl" >&2
  exit 1
fi

currentVersion=$(sed -n 's/^  version = "\(.*\)";/\1/p' package.nix)

if [[ "$currentVersion" == "$latestVersion" ]]; then
  echo "jagex-launcher is already up-to-date: $currentVersion"
  exit 0
fi

url="https://rs-launcher-updates.runescape.com/production/linux/x64/releases/${latestVersion}/jagex-launcher-beta-linux-x86_64.AppImage"
hash=$(nix store prefetch-file --json --hash-type sha256 "$url" | sed -n 's/.*"hash":"\([^"]*\)".*/\1/p')

if [[ -z "$hash" ]]; then
  echo "Could not prefetch $url" >&2
  exit 1
fi

sed -i \
  -e "s|^  version = \".*\";|  version = \"${latestVersion}\";|" \
  -e "s|^    hash = \"sha256-.*\";|    hash = \"${hash}\";|" \
  package.nix

echo "Updated jagex-launcher from $currentVersion to $latestVersion"
