#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

STREAMING_ROOT=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")
# shellcheck source=/dev/null
source "$STREAMING_ROOT/lib/platform.sh"
# shellcheck source=/dev/null
source "$STREAMING_ROOT/lib/cli.sh"
streaming_cli moonlight "$@"
