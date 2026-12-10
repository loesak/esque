#!/usr/bin/env bash
# Start the esque devcontainer with the official devcontainer CLI (the spec's
# reference implementation). Then open the project in the container from the
# editor (Zed: "Open in Container"), which attaches to it instead of building.
#
# Rebuilds only when needed: the container is labelled with a fingerprint of
# .devcontainer/, and is recreated when that changes (config edits, Dependabot
# lock updates, branch switches). Otherwise the existing container is reused.
#
# Run on the host, not inside the container. Needs Docker and Node (for npx).
#
#   .devcontainer/start.sh              # start; recreate only if .devcontainer/ changed
#   .devcontainer/start.sh --rebuild    # recreate the container (cached image layers)
#   .devcontainer/start.sh --no-cache   # recreate, rebuilding every image layer
set -euo pipefail

usage() { echo "usage: $0 [--rebuild | --no-cache]"; }

if [[ -f /.dockerenv ]]; then
  echo "start.sh: run this on the host, not inside the devcontainer" >&2
  exit 1
fi

rebuild=false
no_cache=false
for arg in "$@"; do
  case "$arg" in
    --rebuild) rebuild=true ;;
    --no-cache) rebuild=true no_cache=true ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dir="$root/.devcontainer"
hash_label="esque.devcontainer.hash"

# Fingerprint of everything that defines the container (this script excluded).
hash="$(cd "$dir" && find . -type f ! -name start.sh -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-16)"

existing="$(docker ps -aq --filter "label=devcontainer.local_folder=$root")"
if [[ -n "$existing" ]]; then
  current="$(docker inspect -f "{{index .Config.Labels \"$hash_label\"}}" $existing | sort -u)"
  if $rebuild || [[ "$current" != "$hash" ]]; then
    $rebuild || echo "start.sh: .devcontainer/ changed since the container was created; recreating it"
    # shellcheck disable=SC2086
    docker rm -f $existing >/dev/null
  fi
fi

# The default labels (so editors can find the container) plus the fingerprint.
args=(up --workspace-folder "$root"
  --id-label "devcontainer.local_folder=$root"
  --id-label "devcontainer.config_file=$dir/devcontainer.json"
  --id-label "$hash_label=$hash")
$no_cache && args+=(--build-no-cache)

npx -y @devcontainers/cli "${args[@]}"
