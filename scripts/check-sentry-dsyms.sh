#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

# Accept a file or stdin so the check can also run against a revision from git.
workflow=$(cat "${1:-.github/workflows/_testflight.yml}")

fail() {
    echo "error: TestFlight dSYMs: $1" >&2
    exit 1
}

# Read one step's body so an unrelated artifact or env var cannot satisfy the check.
step() {
    printf '%s\n' "$workflow" | while IFS= read -r line; do
        case "$line" in
            "      - name: $1") found=1 ;;
            '      - '*) if [ "${found:-0}" = 1 ]; then break; fi ;;
            *) if [ "${found:-0}" = 1 ]; then printf '%s\n' "$line"; fi ;;
        esac
    done
}

version_command='          elif ! cli_version=$(npx --yes --package=@sentry/cli@"$SENTRY_CLI_VERSION" -- sentry-cli --version) ||'
version_check='               [ "$cli_version" != "sentry-cli $SENTRY_CLI_VERSION" ]; then'
upload_command='          elif npx --yes --package=@sentry/cli@"$SENTRY_CLI_VERSION" -- sentry-cli debug-files upload \'

bare_calls=$(printf '%s\n' "$workflow" |
    grep -Ev '^[[:space:]]*#' |
    grep -E '(^|[^[:alnum:]_-])sentry-cli([^[:alnum:]_-]|$)' |
    grep -Fvx -e "$version_command" -e "$version_check" -e "$upload_command" || true)
[ -z "$bare_calls" ] || fail 'invoke sentry-cli through npx with the pinned package.'

upload=$(step 'Upload Sentry debug symbols')
version=$(printf '%s\n' "$upload" | grep -E '^[[:space:]]*SENTRY_CLI_VERSION:' || true)
[ "$(printf '%s\n' "$version" | grep -c . || true)" -eq 1 ] &&
    printf '%s\n' "$version" | grep -Eq '^[[:space:]]*SENTRY_CLI_VERSION: [0-9]+\.[0-9]+\.[0-9]+$' ||
    fail 'set one exact x.y.z SENTRY_CLI_VERSION in the upload step.'
for line in "$version_command" "$version_check" "$upload_command"; do
    printf '%s\n' "$upload" | grep -Fxq "$line" || fail 'verify and use the pinned CLI in the upload step.'
done

artifact=$(step 'Retain Sentry debug symbols')
for line in "        if: steps.sentry-dsyms.outputs.retain_dsyms == 'true'" \
    '        uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2' \
    '          path: build/dsyms' '          retention-days: 3' '          if-no-files-found: warn'; do
    printf '%s\n' "$artifact" | grep -Fxq "$line" || fail 'retain dSYMs for three days when the upload fails.'
done
