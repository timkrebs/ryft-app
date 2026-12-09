#!/bin/sh
# Show the next changelog with make unreleased and recent sessions with make status.
# Fold both into their history files with make release. Validate fragments and PR edits with make lint.
set -eu
LC_ALL=C
export LC_ALL

sections='Added Changed Deprecated Removed Fixed Security'
slug_pattern='[a-z0-9][a-z0-9._-]*'
date_pattern='[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
status_heading='^# Status — '"$date_pattern"'$'
newline='
'

die() {
    printf 'docs-fragments: %s\n' "$*" >&2
    exit 1
}

valid_name() {
    [ -f "$1" ] && [ "${1#*"$newline"}" = "$1" ] &&
        printf '%s\n' "${1##*/}" | grep -Eq "$2"
}

check_fragments() {
    invalid=0
    for file in changelog.d/*.md changelog.d/.*.md changelog.d/.md; do
        [ -e "$file" ] || [ -L "$file" ] || continue
        if ! valid_name "$file" "^$slug_pattern\.md$"; then
            printf '%s: use a regular file named <branch-slug>.md with lowercase letters, digits, dots, underscores or hyphens.\n' "$file" >&2
            invalid=1
            continue
        fi
        if issue=$(awk -v sections="$sections" '
            function fail(message) { failed = 1; print "line " FNR ": " message; exit 1 }
            /^[[:space:]]*$/ { next }
            /^### / {
                if (section && !item) fail("add a list item to the section above")
                if (!index(" " sections " ", " " substr($0, 5) " ") || substr($0, 5) ~ / /)
                    fail("use a section heading from " sections)
                section = 1
                item = 0
                next
            }
            !section { fail("start with a Keep a Changelog section heading") }
            /^ *##?([[:space:]]|$)/ { fail("use only Keep a Changelog section headings") }
            /^- / { item = 1; next }
            /^  / && item { next }
            { fail("start a list item with \"- \" or indent its continuation by two spaces") }
            END {
                if (failed) exit 1
                if (!section) fail("add a Keep a Changelog section heading and a list item")
                if (!item) fail("add a list item to the last section")
            }
        ' "$file"); then
            continue
        fi
        printf '%s: %s.\n' "$file" "${issue:-could not read the fragment}" >&2
        invalid=1
    done
    for file in docs/status/*.md docs/status/.*.md docs/status/.md; do
        [ -e "$file" ] || [ -L "$file" ] || continue
        if ! valid_name "$file" "^$date_pattern-$slug_pattern\.md$"; then
            printf '%s: use a regular file named yyyy-mm-dd-<branch-slug>.md.\n' "$file" >&2
            invalid=1
            continue
        fi
        name=${file##*/}
        entry_date=${name%"${name#??????????}"}
        if issue=$(awk -v heading="## $entry_date · " '
            NR == 1 { title = index($0, heading) == 1 && substr($0, length(heading) + 1) ~ /[^[:space:]]/ }
            /^PR #[0-9]+ \(`[^`[:space:]]+`\)\.$/ || /^Branch `[^`[:space:]]+`\.$/ { branch = 1 }
            /^- (Done|Open|Blocked)([^[:alnum:]_]|$)/ { item = 1 }
            END {
                if (!title) print "start with \"" heading "<title>\" using the date in the file name"
                else if (!branch) print "add a PR number and branch line, or a Branch line"
                else if (!item) print "add a Done, Open or Blocked list item"
                else exit 0
                exit 1
            }
        ' "$file"); then
            continue
        fi
        printf '%s: %s.\n' "$file" "${issue:-could not read the fragment}" >&2
        invalid=1
    done
    return "$invalid"
}

# Keep a marker at EOF so shell substitution preserves trailing newlines.
without_pointer() {
    case $1 in
        '> '*"$newline"*)
            content=${1#*"$newline"}
            printf '%s' "${content#"$newline"}"
            ;;
        '> '*) printf '.' ;;
        *) printf '%s' "$1" ;;
    esac
}

check_in_place() {
    if [ "${GITHUB_EVENT_NAME:-}" = pull_request ]; then
        base=$(git rev-parse --verify HEAD^1) || die "a pull request checkout needs its first parent"
        branch=${GITHUB_HEAD_REF:-}
    elif [ "${GITHUB_ACTIONS+x}" = x ] || [ -n "${GITHUB_EVENT_NAME:-}" ]; then
        return
    else
        if ! git show-ref --verify --quiet refs/remotes/origin/main; then
            printf '%s\n' 'docs-fragments: origin/main is missing. Skipping the in-place edit check.'
            return
        fi
        base=$(git merge-base HEAD origin/main) || die "could not find the base with origin/main"
        branch=$(git symbolic-ref --quiet --short HEAD || :)
        if [ "${PR_NUMBER+x}" != x ]; then
            case $branch in
                chore/fleet-memory) PR_NUMBER=125 ;;
                chore/fleet-models) PR_NUMBER=138 ;;
                feat/health-groups) PR_NUMBER=144 ;;
                ci/nightly-full-plan) PR_NUMBER=149 ;;
                feat/rft-142-ryft-age-ui) PR_NUMBER=169 ;;
                beta/defaults-on) PR_NUMBER=216 ;;
                analytics/beta-events) PR_NUMBER=218 ;;
                figma/glass) PR_NUMBER=219 ;;
                figma/today-t1) PR_NUMBER=220 ;;
            esac
        fi
    fi

    case $branch in
        release/*)
            if git diff --quiet "$base" -- VERSION; then
                :
            elif [ "$?" -eq 1 ]; then
                return 0
            else
                die "could not compare VERSION with the base"
            fi
            ;;
    esac

    invalid=0
    for file in CHANGELOG.md docs/STATUS.md; do
        before=$(git show "$base:$file" && printf '.') || die "could not read $file at the base"
        after=
        if [ -e "$file" ]; then
            after=$(cat "$file" && printf '.') || die "could not read $file"
        fi
        [ "$(without_pointer "$before")" != "$(without_pointer "$after")" ] || continue

        slug='<branch-slug>'
        if [ -n "$branch" ]; then
            slug=$(printf '%s\n' "$branch" | sed 's@/@-@g')
        fi
        case $file in
            CHANGELOG.md)
                message="$file is edited in place. Put the lines in changelog.d/$slug.md instead (### Added/Changed/Fixed/… and \"- \" lines); make release folds them in."
                ;;
            docs/STATUS.md)
                today=${DOCS_FRAGMENTS_DATE:-$(date +%Y-%m-%d)}
                message="$file is edited in place. Put this session's entry in docs/status/$today-$slug.md instead; make status shows it, the release PR folds it in."
                ;;
        esac
        # Remove this list when these PRs are merged or closed.
        case ${PR_NUMBER:-} in
            125|138|144|149|169|216|218|219|220)
                printf '::warning::%s (allowed until this PR is merged)\n' "$message" >&2
                ;;
            *)
                printf '%s\n' "$message" >&2
                invalid=1
                ;;
        esac
    done
    return "$invalid"
}

check() {
    result=0
    check_fragments || result=1
    check_in_place || result=1
    return "$result"
}

# Read Unreleased first, then fragments in file-name order. Keep the existing section order.
changelog() {
    mode=$1
    heading=$2
    shift 2
    awk -v mode="$mode" -v heading="$heading" -v sections="$sections" '
        function add_line(line) {
            # Keep internal blank lines, but leave the section boundaries to the renderer.
            if (line ~ /^[[:space:]]*$/) {
                if (body[section] != "") blanks = blanks line "\n"
            } else {
                body[section] = body[section] blanks line "\n"
                blanks = ""
            }
        }
        function print_section(name) {
            print ""
            if (name != "") print "### " name
            printf "%s", body[name]
        }
        FILENAME == ARGV[1] {
            if ($0 == "## [Unreleased]") {
                found = active = 1
                print
                if (mode == "fold") {
                    print ""
                    print heading
                }
                next
            }
            if (active && /^## /) active = 0
            if (!active) {
                if (mode == "fold") {
                    if (found) history[++history_count] = $0
                    else print
                }
                next
            }
        }
        FNR == 1 { section = blanks = "" }
        /^### / {
            section = substr($0, 5)
            blanks = ""
            if (FILENAME == ARGV[1] && !existing[section]++)
                order[++section_count] = section
            next
        }
        { add_line($0) }
        END {
            if (!found) exit 1
            if (body[""] != "") print_section("")
            for (i = 1; i <= section_count; i++) print_section(order[i])
            count = split(sections, names, " ")
            added = 0
            for (i = 1; i <= count; i++) {
                name = names[i]
                if (!existing[name] && body[name] != "") {
                    print_section(name)
                    added++
                }
            }
            if (mode == "unreleased" && body[""] == "" && !section_count && !added) {
                print ""
                print "(nothing unreleased)"
            }
            if (history_count) print ""
            for (i = 1; i <= history_count; i++) print history[i]
        }
    ' CHANGELOG.md "$@"
}

unreleased() {
    set -- changelog.d/*.md
    [ -e "$1" ] || set --
    changelog unreleased "" "$@"
}

print_status_fragments() {
    [ "$#" -gt 0 ] || return 0
    awk '
        FNR == 1 {
            if (NR > 1) print ""
            blanks = ""
        }
        /^[[:space:]]*$/ { blanks = blanks $0 "\n"; next }
        { printf "%s", blanks; print; blanks = "" }
    ' "$@"
}

status() {
    set --
    for file in docs/status/*.md; do
        [ -e "$file" ] || continue
        set -- "$file" "$@"
    done
    print_status_fragments "$@"
    [ "$#" -eq 0 ] || printf '\n'
    printf '%s\n' 'Older entries are in docs/STATUS.md.'
}

fold() {
    version=$1
    release_date=$2
    printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || die "use a version in X.Y.Z form"
    printf '%s\n' "$release_date" | grep -Eq "^$date_pattern$" || die "use a date in yyyy-mm-dd form"
    check_fragments || exit 1
    [ "$(grep -cxF '## [Unreleased]' CHANGELOG.md)" = 1 ] || die "CHANGELOG.md needs exactly one '## [Unreleased]' heading"
    [ "$(grep -cxE "$status_heading" docs/STATUS.md)" = 1 ] || die "docs/STATUS.md needs one '# Status — yyyy-mm-dd' heading"

    # Render both files before replacing either of them.
    mkdir -p build/scratch
    scratch=$(mktemp -d build/scratch/docs-fragments.XXXXXX)
    trap 'rm -rf "$scratch"' 0
    trap 'exit 1' HUP INT TERM

    for file in CHANGELOG.md docs/STATUS.md; do
        [ -f "$file" ] && [ -w "$file" ] || die "cannot replace $file"
    done
    set --
    for file in docs/status/*.md; do
        [ -e "$file" ] || continue
        set -- "$file" "$@"
    done
    if [ "$#" -gt 0 ]; then
        # Insert after the preamble. If there are no old entries, append after the last line.
        insert_after=$(awk '/^## / { print NR - 1; found = 1; exit } END { if (!found) print NR }' docs/STATUS.md)
        [ "$insert_after" -gt 0 ] || die "put the status heading before the first entry in docs/STATUS.md"
        {
            if ! sed -n "${insert_after}p" docs/STATUS.md | grep -q '^[[:space:]]*$'; then
                printf '\n'
            fi
            print_status_fragments "$@"
            printf '\n'
        } > "$scratch/status-entries.md"
        sed -e "s/$status_heading/# Status — $release_date/" \
            -e "${insert_after}r $scratch/status-entries.md" docs/STATUS.md > "$scratch/STATUS.md"
    else
        sed "s/$status_heading/# Status — $release_date/" docs/STATUS.md > "$scratch/STATUS.md"
    fi

    for directory in . docs changelog.d docs/status; do
        [ ! -d "$directory" ] || [ -w "$directory" ] || die "cannot write to $directory"
    done
    install_fold "## [$version] - $release_date"
    if [ "$#" -gt 0 ]; then
        rm "$@"
    fi
}

install_fold() {
    heading=$1
    set -- changelog.d/*.md
    if [ -e "$1" ]; then
        changelog fold "$heading" "$@" > "$scratch/CHANGELOG.md"
    else
        set --
        # Keep the original release awk for the no-fragment case.
        awk -v heading="$heading" '
            { print }
            $0 == "## [Unreleased]" { print ""; print heading }
        ' CHANGELOG.md > "$scratch/CHANGELOG.md"
    fi
    mv "$scratch/CHANGELOG.md" CHANGELOG.md
    mv "$scratch/STATUS.md" docs/STATUS.md
    if [ "$#" -gt 0 ]; then
        rm "$@"
    fi
}

self_test() (
    script="$(pwd)/scripts/docs-fragments.sh"
    scratch=$(mktemp -d)
    trap 'rm -rf "$scratch"' 0
    trap 'exit 1' HUP INT TERM
    cd "$scratch"
    unset GITHUB_ACTIONS GITHUB_EVENT_NAME GITHUB_HEAD_REF PR_NUMBER
    export DOCS_FRAGMENTS_DATE=2026-12-09
    export GIT_AUTHOR_DATE=2026-12-09T00:00:00Z GIT_COMMITTER_DATE=2026-12-09T00:00:00Z

    run() { sh "$script" "$@"; }
    commit() { git -c user.name=t -c user.email=t@example.invalid commit -qm "$1"; }
    same() {
        if [ "$(git hash-object --no-filters "$1")" != "$(git hash-object --no-filters "$2")" ]; then
            git diff --no-index -- "$1" "$2" >&2 || :
            die "self-test expected $1 to match $2"
        fi
    }
    fails() {
        if run "$@" > output 2>&1; then
            die "self-test expected failure from $*"
        fi
    }
    contains() {
        grep -qF "$1" output || die "self-test expected '$1' in $* output: $(cat output)"
    }

    git init -q -b test/fragments
    mkdir -p docs
    printf '1.0.0\n' > VERSION
    cat > CHANGELOG.md <<'EOF'
# Changelog

## [Unreleased]

### Fixed
- Existing fix

### Changed
- Existing change

## [1.0.0] - 2026-12-01

### Added
- An old entry
EOF
    cat > docs/STATUS.md <<'EOF'
> Status pointer

# Status — 2026-12-01

## 2026-12-01 · Oldest

- Done. First release.
EOF
    git add VERSION CHANGELOG.md docs/STATUS.md
    commit base
    git update-ref refs/remotes/origin/main HEAD

    awk -v heading='## [1.1.0] - 2026-12-09' '
        { print }
        $0 == "## [Unreleased]" { print ""; print heading }
    ' CHANGELOG.md > expected-old
    run fold 1.1.0 2026-12-09
    same CHANGELOG.md expected-old
    git restore CHANGELOG.md docs/STATUS.md
    mkdir -p changelog.d docs/status
    run fold 1.1.0 2026-12-09
    same CHANGELOG.md expected-old
    git restore CHANGELOG.md docs/STATUS.md

    printf '### Fixed\n- Fix B\n\n### Security\n- Security B\n' > changelog.d/b.md
    printf '### Added\n- Added A\n\n### Fixed\n- Fix A\n  continued\n' > changelog.d/a.md
    printf '## 2026-12-08 · B\n\n%s\n\n- Open. B.\n' "PR #2 (\`test/b\`)." > docs/status/2026-12-08-b.md
    printf '## 2026-12-08 · A\n\n%s\n\n- Done. A.\n' "Branch \`test/a\`." > docs/status/2026-12-08-a.md
    printf '## 2026-12-09 · C\n\n%s\n\n- Blocked. C.\n' "Branch \`test/c\`." > docs/status/2026-12-09-c.md
    cat > expected-unreleased <<'EOF'
## [Unreleased]

### Fixed
- Existing fix
- Fix A
  continued
- Fix B

### Changed
- Existing change

### Added
- Added A

### Security
- Security B
EOF
    cat > expected-status-fragments <<'EOF'
## 2026-12-09 · C

Branch `test/c`.

- Blocked. C.

## 2026-12-08 · B

PR #2 (`test/b`).

- Open. B.

## 2026-12-08 · A

Branch `test/a`.

- Done. A.
EOF
    run unreleased > output
    same output expected-unreleased
    run status > output
    { cat expected-status-fragments; printf '\nOlder entries are in docs/STATUS.md.\n'; } > expected-status
    same output expected-status

    git switch -q -c release/v1.1.0
    printf '1.1.0\n' > VERSION
    run fold 1.1.0 2026-12-09
    {
        printf '# Changelog\n\n## [Unreleased]\n\n## [1.1.0] - 2026-12-09\n'
        sed '1d' expected-unreleased
        printf '\n'
        sed -n '/^## \[1\.0\.0\]/,$p' expected-old
    } > expected-fold
    same CHANGELOG.md expected-fold
    {
        printf '> Status pointer\n\n# Status — 2026-12-09\n\n'
        cat expected-status-fragments
        printf '\n## 2026-12-01 · Oldest\n\n- Done. First release.\n'
    } > expected-status
    same docs/STATUS.md expected-status
    for file in changelog.d/*.md docs/status/*.md; do
        [ ! -e "$file" ] || die "self-test expected $file to be deleted"
    done
    run unreleased > output
    contains '(nothing unreleased)'
    run check
    git restore VERSION
    fails check
    contains 'CHANGELOG.md is edited in place.'
    contains 'docs/STATUS.md is edited in place.'

    # A bad fragment leaves both history files and every fragment in place.
    git restore CHANGELOG.md docs/STATUS.md
    printf '### Improved\n- Unknown\n' > changelog.d/bad.md
    printf '### Improved\n- Unknown\n' > expected-bad
    printf '## 2026-12-09 · C\n\n%s\n\n- Done. C.\n' "Branch \`test/c\`." > docs/status/2026-12-09-c.md
    cat docs/status/2026-12-09-c.md > expected-fragment
    git show HEAD:CHANGELOG.md > expected-fold
    git show HEAD:docs/STATUS.md > expected-status
    fails fold 1.1.0 2026-12-09
    contains 'changelog.d/bad.md'
    same CHANGELOG.md expected-fold
    same docs/STATUS.md expected-status
    same changelog.d/bad.md expected-bad
    same docs/status/2026-12-09-c.md expected-fragment
    rm changelog.d/bad.md docs/status/2026-12-09-c.md

    git switch -q test/fragments
    sed 's/Existing fix/Edited fix/' expected-fold > CHANGELOG.md
    fails check
    contains 'CHANGELOG.md is edited in place. Put the lines in changelog.d/test-fragments.md'
    PR_NUMBER=220 run check > output 2>&1
    contains '::warning::CHANGELOG.md is edited in place.'
    contains 'allowed until this PR is merged'
    PR_NUMBER=221 fails check
    contains 'CHANGELOG.md is edited in place.'
    git restore CHANGELOG.md
    printf '\n## 2026-12-09 · New\n' >> docs/STATUS.md
    fails check
    contains 'docs/STATUS.md is edited in place.'
    contains 'docs/status/2026-12-09-test-fragments.md'
    git restore docs/STATUS.md

    { printf '> Changelog pointer\n\n'; cat expected-fold; } > CHANGELOG.md
    { printf '> Updated status pointer\n'; sed '1d' expected-status; } > docs/STATUS.md
    run check

    # CI compares with the merge commit's first parent, even if origin/main differs.
    printf '\n- Done. This entry is already on the PR base.\n' >> docs/STATUS.md
    git add CHANGELOG.md docs/STATUS.md
    commit "advance PR base"
    git update-ref refs/remotes/origin/main HEAD^
    git switch -q -c test/ci-head
    sed 's/Existing fix/Edited fix/' CHANGELOG.md > output
    mv output CHANGELOG.md
    git add CHANGELOG.md
    commit edit
    git switch -q test/fragments
    git -c user.name=t -c user.email=t@example.invalid merge --no-ff --no-edit test/ci-head > output
    GITHUB_ACTIONS=true GITHUB_EVENT_NAME=pull_request GITHUB_HEAD_REF=test/ci-head PR_NUMBER=221 fails check
    contains 'CHANGELOG.md is edited in place. Put the lines in changelog.d/test-ci-head.md'
    if grep -qF 'docs/STATUS.md is edited in place.' output; then
        die "self-test counted a status edit already on the PR base"
    fi
    GITHUB_ACTIONS=true GITHUB_EVENT_NAME=pull_request GITHUB_HEAD_REF=test/ci-head PR_NUMBER=220 run check > output 2>&1
    contains '::warning::CHANGELOG.md is edited in place.'
    GITHUB_ACTIONS=true GITHUB_EVENT_NAME=push run check
    git restore --source=HEAD^1 CHANGELOG.md
    git update-ref refs/remotes/origin/main HEAD^1

    printf '%s\n' '- Missing section' > changelog.d/bad.md
    printf '### Added\nNot a list item\n' > changelog.d/text.md
    printf '## 2026-12-07 · Wrong date\n\n%s\n\n- Done. B.\n' "Branch \`test/b\`." > docs/status/2026-12-08-b.md
    printf '## 2026-12-09 · No item\n\n%s\n' "Branch \`test/c\`." > docs/status/2026-12-09-c.md
    fails check
    contains 'changelog.d/bad.md'
    contains 'changelog.d/text.md'
    contains 'docs/status/2026-12-08-b.md'
    contains 'docs/status/2026-12-09-c.md'
    printf '%s\n' 'docs-fragments: self-test passed'
)

case ${1:-} in
    unreleased) unreleased ;;
    status) status ;;
    fold)
        [ "$#" -eq 3 ] || die "usage: $0 fold VERSION DATE"
        fold "$2" "$3"
        ;;
    check) check ;;
    --self-test) self_test ;;
    *) die "usage: $0 unreleased | status | fold VERSION DATE | check | --self-test" ;;
esac
