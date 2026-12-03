#!/usr/bin/env bash
# Print one line per Bats result and preserve failure details.
set -u
dir=$(cd -- "$(dirname -- "$0")" && pwd)
command -v bats >/dev/null || { printf 'bats is required\n' >&2; exit 1; }
tests=("$dir/"*.bats)
total=$(bats --count "${tests[@]}") || exit
index=0 passed=0 failed=0
for file in "${tests[@]}"; do
    transcript=$(bats --tap "$file")
    result=$?
    while IFS= read -r line; do
        case $line in
            'ok '*) label=PASS; ((passed+=1)) ;;
            'not ok '*) label=FAIL; ((failed+=1)) ;;
            '# '*) printf '    %s\n' "$line"; continue ;;
            1..*) continue ;;
            *) printf '%s\n' "$line"; continue ;;
        esac
        ((index+=1))
        title=${line#*ok }
        printf '[%d/%d] %s %s :: %s\n' "$index" "$total" "$label" "${file##*/}" "${title#* }"
    done <<< "$transcript"
    if (( result != 0 && failed == 0 )); then exit "$result"; fi
done
printf '[INFO] %d passed, %d failed, %d total\n' "$passed" "$failed" "$total"
(( failed == 0 && index == total ))
