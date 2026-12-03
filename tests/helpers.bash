#!/usr/bin/env bash
setup_env() {
    REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
    STREAMING_ROOT="$REPO"
    export STREAMING_ROOT
}
