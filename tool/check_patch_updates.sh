#!/usr/bin/env bash
# Succeeds when everything between a commit and HEAD is a patch-level package
# update: only pubspec.yaml and pubspec.lock changed, and every package in the
# lockfile kept its major and minor version. Reading the lockfile rather than
# the pull request's title also catches the packages an update pulls in.
#
#   tool/check_patch_updates.sh origin/main
#
# Exits 1 when an update needs a person to look at it, 2 when it can't tell.
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "Usage: tool/check_patch_updates.sh <base commit>" >&2
  exit 2
fi
base=$1
cd "$(git rev-parse --show-toplevel)"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# One "name source|url version" line per package.
packages() {
  awk '
    /^[^ ]/ { inside = ($1 == "packages:") }
    !inside { next }
    /^  [^ ]+:$/ { name = $1; sub(/:$/, "", name); url = "" }
    /^      url:/ { url = $2 }
    /^    source:/ { source = $2 }
    /^    version:/ { gsub(/"/, "", $2); print name, source "|" url, $2 }
  ' "$1"
}

git diff --name-only "$base" HEAD >"$work/files" || exit 2
git show "$base:pubspec.lock" >"$work/before.lock" || exit 2
git show HEAD:pubspec.lock >"$work/after.lock" || exit 2
packages "$work/before.lock" >"$work/before"
packages "$work/after.lock" >"$work/after"
if [ ! -s "$work/before" ] || [ ! -s "$work/after" ]; then
  echo "No packages found in pubspec.lock." >&2
  exit 2
fi

{
  grep -vxE 'pubspec\.(yaml|lock)' "$work/files" | sed 's/^/changes /' || true
  awk '
    # Splits 1.2.3 or 1.2.3+4 into v. Anything else, such as a pre-release,
    # is not a plain version.
    function plain(version, v) {
      if (version !~ /^[0-9]+\.[0-9]+\.[0-9]+(\+[0-9]+)?$/) return 0
      split(version, v, /[.+]/)
      return 1
    }
    function is_patch(from, to,    a, b) {
      if (!plain(from, a) || !plain(to, b)) return 0
      if (a[1] != b[1] || a[2] != b[2]) return 0
      # Before 0.1.0, every release may break its users.
      if (a[1] == 0 && a[2] == 0) return 0
      if (b[3] != a[3]) return b[3] + 0 > a[3] + 0
      return b[4] + 0 > a[4] + 0
    }
    NR == FNR { from[$1] = $3; origin[$1] = $2; next }
    { seen[$1] = 1 }
    !($1 in from) { print "adds " $1 " " $3; next }
    $2 != origin[$1] { print "moves " $1 " to another source"; next }
    $3 != from[$1] && !is_patch(from[$1], $3) {
      print "updates " $1 " from " from[$1] " to " $3
    }
    END { for (name in from) if (!(name in seen)) print "removes " name }
  ' "$work/before" "$work/after"
} >"$work/reasons"

if [ -s "$work/reasons" ]; then
  echo "Not only patch updates. This change:"
  sed 's/^/  /' "$work/reasons"
  exit 1
fi
if cmp -s "$work/before" "$work/after"; then
  echo "No package versions changed."
  exit 1
fi
echo "Only patch updates:"
grep -vxFf "$work/before" "$work/after" | awk '{ print "  " $1 " " $3 }'
