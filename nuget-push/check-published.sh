#!/bin/sh
# usage: check-published.sh <commit> <package.nupkg>...
# Fails when nuget.org has one of the versions from another commit. The same commit is fine: a re-run finishes a half push.
set -eu

commit=$1
shift
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failed=0
fail() { echo "::error::$1"; failed=1; }
value() { sed -n "s|.*<$1>\\([^<]*\\)</$1>.*|\\1|p" "$2" | head -n 1 | tr '[:upper:]' '[:lower:]'; }
built_from() { sed -n 's|.*<repository [^>]*commit="\([0-9a-f]*\)".*|\1|p' "$1" | head -n 1; }

for package in "$@"; do
  unzip -p "$package" '*.nuspec' > "$work/packed"
  id=$(value id "$work/packed")
  version=$(value version "$work/packed")
  if [ "$(built_from "$work/packed")" != "$commit" ]; then
    fail "$package does not name the commit $commit it was built from"
    continue
  fi
  status=$(curl -sS --retry 3 -o "$work/published" -w '%{http_code}' "https://api.nuget.org/v3-flatcontainer/$id/$version/$id.nuspec")
  case $status in
    404) echo "$id $version is new" ;;
    200)
      published=$(built_from "$work/published")
      if [ "$published" = "$commit" ]; then
        echo "$id $version is on nuget.org already, from this commit"
      else
        fail "$id $version is on nuget.org already, from commit ${published:-unknown}; release a new version"
      fi
      ;;
    *) fail "nuget.org answered $status for $id $version" ;;
  esac
done
exit "$failed"
