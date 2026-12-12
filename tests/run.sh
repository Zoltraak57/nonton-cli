#!/bin/sh
# Test runner: sources the CLI with NONTON_CLI_LIB=1, then runs tests/test_*.sh.
set -u

cd "$(dirname "$0")" || exit 1
unset NONTON_MENU NONTON_ANIME_CLI NONTON_FILM_CLI

tests=0
failures=0

assert_eq() {
    tests=$((tests + 1))
    if [ "$1" = "$2" ]; then
        printf 'ok - %s\n' "$3"
    else
        failures=$((failures + 1))
        printf 'not ok - %s\n  expected: [%s]\n  actual:   [%s]\n' "$3" "$1" "$2" >&2
    fi
}

assert_contains() {
    tests=$((tests + 1))
    case "$2" in
        *"$1"*) printf 'ok - %s\n' "$3" ;;
        *)
            failures=$((failures + 1))
            printf 'not ok - %s\n  missing: [%s]\n  in:      [%s]\n' "$3" "$1" "$2" >&2
            ;;
    esac
}

assert_not_contains() {
    tests=$((tests + 1))
    case "$2" in
        *"$1"*)
            failures=$((failures + 1))
            printf 'not ok - %s\n  unexpected: [%s]\n  in:         [%s]\n' "$3" "$1" "$2" >&2
            ;;
        *) printf 'ok - %s\n' "$3" ;;
    esac
}

for _test_file in test_*.sh; do
    [ -f "$_test_file" ] || continue
    . "./$_test_file"
done

printf '\n%s tests, %s failures\n' "$tests" "$failures"
[ "$failures" -eq 0 ]
