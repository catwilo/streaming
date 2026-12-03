#!/usr/bin/env bash
# Identify the platform and find binaries without following our wrappers.
fail() {
    printf 'streaming: %s\n' "$*" >&2
    exit 1
}
platform_detect() {
    if [[ ${PREFIX:-} == /data/data/*/files/usr ||
          ${PREFIX:-} == /data/user/*/files/usr ||
          -n ${TERMUX_VERSION:-} ]]; then
        printf '%s\n' termux
    elif [[ -f /etc/debian_version ]]; then
        printf '%s\n' debian
    else
        fail "Supported platforms: Debian and Termux."
    fi
}
streaming_binary() {
    local name=$1 override=$2 candidate dir
    local -a dirs candidates=()
    if [[ -n $override ]]; then
        candidates=("$override")
    else
        IFS=: read -r -a dirs <<< "/usr/bin:/usr/local/bin:$PATH"
        for dir in "${dirs[@]}"; do
            [[ $dir == /* ]] && candidates+=("$dir/$name")
        done
    fi
    for candidate in "${candidates[@]}"; do
        [[ $candidate == /* && -f $candidate && -x $candidate ]] || continue
        if [[ $candidate -ef $STREAMING_ROOT/run_sunshine.sh ||
              $candidate -ef $STREAMING_ROOT/run_moonlight.sh ||
              ( $candidate == "$HOME/.local/bin/sunshine" && -z $override ) ]]; then
            continue
        fi
        printf '%s\n' "$candidate"
        return 0
    done
    return 1
}
