#!/bin/sh
# Installs or updates Notenv for the current user. Nothing needs root, and your store is never touched.
# NOTENV_DOWNLOAD_URL points it at another copy of the release files.
set -eu

base="${NOTENV_DOWNLOAD_URL:-https://github.com/ContextNine/ctx9/releases/download/notenv}"
app="$HOME/.local/share/notenv-cli"
link="$HOME/.local/bin/notenv"

fail() {
  echo "notenv: $1" >&2
  exit 1
}

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) platform=darwin-arm64 ;;
  Linux-x86_64) platform=linux-x64 ;;
  *) fail "no build for $(uname -s) $(uname -m). Notenv runs on Apple silicon Macs and 64-bit Intel or AMD Linux." ;;
esac
command -v git >/dev/null || fail "Git is required."
if [ -e "$link" ] || [ -L "$link" ]; then
  [ "$(readlink "$link" || true)" = "$app/bin/notenv" ] || fail "$link was installed another way. Remove it first, or update it the way you installed it."
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
archive="notenv-$platform.tar.gz"
echo "Downloading Notenv for $platform"
curl -fsSL -o "$work/$archive" "$base/$archive"
curl -fsSL -o "$work/SHA256SUMS" "$base/SHA256SUMS"
grep "  $archive\$" "$work/SHA256SUMS" >"$work/expected" || fail "no checksum for $archive"
if command -v sha256sum >/dev/null; then
  (cd "$work" && sha256sum -c expected >/dev/null) || fail "the download does not match its checksum"
else
  (cd "$work" && shasum -a 256 -c expected >/dev/null) || fail "the download does not match its checksum"
fi

mkdir -p "$app.new" "$(dirname "$link")"
tar -xzf "$work/$archive" -C "$app.new" --strip-components 1
"$app.new/bin/notenv" --version >/dev/null || fail "the new version does not start"
rm -rf "$app"
mv "$app.new" "$app"
ln -sfn "$app/bin/notenv" "$link"

version="$(sed -n 's/.*"version": "\(.*\)",/\1/p' "$app/release.json")"
echo "Installed Notenv $version at $link"
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) echo "Add $HOME/.local/bin to your PATH to run it as notenv." ;;
esac
