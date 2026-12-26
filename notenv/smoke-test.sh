#!/bin/sh
# Installs Notenv from the files in "$1" into an empty home, then stores and uses a synthetic value.
set -eu
files="$(cd "$1" && pwd)"
here="$(cd "$(dirname "$0")" && pwd)"
HOME="$(mktemp -d)"
export HOME NOTENV_DOWNLOAD_URL="file://$files" NOTENV_NO_NOTIFY=1
export PATH="$HOME/.local/bin:$PATH"
unset XDG_CONFIG_HOME

sh "$here/install.sh"
sh "$here/install.sh"

mkdir -p "$HOME/app/.ctx9"
cd "$HOME/app"
git init -q
printf 'APP_URL=http://localhost:3000\nDATABASE_URL=\n' >.env.base
cat >.ctx9/notenv.yaml <<'YAML'
schema_version: 6
repository: my-app
environments: [local, prod]
environment_sets:
  - id: app
    directory: .
    base_file: .env.base
YAML
notenv init --name laptop --create
printf NOTENV_SENTINEL_DATABASE | notenv set DATABASE_URL --environment local --stdin
notenv exec --environment local -- sh -c '[ "$DATABASE_URL" = NOTENV_SENTINEL_DATABASE ] && [ "$APP_URL" = http://localhost:3000 ]'
if grep -rq NOTENV_SENTINEL "$HOME/.local/share/notenv"; then
  echo "a value was stored unencrypted" >&2
  exit 1
fi
echo "Notenv installed, encrypted a value and delivered it"
