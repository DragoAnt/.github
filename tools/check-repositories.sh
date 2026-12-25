#!/bin/sh
# usage: check-repositories.sh <release caller template> <checkout>...
# One line per difference on stdout; exit 1 when there is any. Checkouts without a solution are skipped.
set -eu

[ $# -ge 2 ] || { echo "usage: $0 <release caller template> <checkout>..." >&2; exit 2; }
template=$1
shift
[ -f "$template" ] || { echo "no template: $template" >&2; exit 2; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# A caller may set only these inputs of the shared release; everything else is the template.
plain() {
  tr -d '\r' < "$1" | sed -E \
    -e '/^    with:$/d' \
    -e '/^      (solution|coverage-threshold|package-tests): [^[:space:]].*$/d'
}

plain "$template" > "$work/template"
found=0
checked=0
differs() { found=$((found + 1)); echo "$name: $1"; }

for repository in "$@"; do
  [ -d "$repository" ] || { echo "no checkout: $repository" >&2; exit 2; }
  name=$(basename "$repository")
  [ -n "$(find "$repository" -name .git -prune -o \( -name '*.slnx' -o -name '*.sln' \) -print)" ] || continue
  checked=$((checked + 1))
  workflows=$repository/.github/workflows

  [ -f "$workflows/ci.yml" ] || differs "no .github/workflows/ci.yml"
  if [ ! -f "$workflows/release.yml" ]; then
    differs "no .github/workflows/release.yml"
  else
    plain "$workflows/release.yml" > "$work/release"
    cmp -s "$work/template" "$work/release" || differs "release.yml is not the caller template"
  fi
  for workflow in "$workflows"/*.yml "$workflows"/*.yaml; do
    [ -f "$workflow" ] || continue
    [ "$(basename "$workflow")" != release.yml ] || continue
    if grep -qiE 'nuget(\.exe)? +push|nuget/login|nuget-push' "$workflow"; then
      differs "$(basename "$workflow") pushes packages"
    fi
  done
done

echo "$checked repositories checked, $found differences" >&2
[ "$checked" -gt 0 ] || { echo "nothing was checked" >&2; exit 2; }
[ "$found" -eq 0 ]
