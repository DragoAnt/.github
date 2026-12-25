#!/bin/sh
# Runs check-published.sh with stand-ins for unzip and curl.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
failed=0

cat > "$work/bin/unzip" <<'S'
#!/bin/sh
cat "$2"
S
cat > "$work/bin/curl" <<'S'
#!/bin/sh
while [ $# -gt 1 ]; do [ "$1" != -o ] || out=$2; shift; done
[ "$1" = https://api.nuget.org/v3-flatcontainer/dragoant.a/1.2.3-beta.1/dragoant.a.nuspec ] || { printf 500; exit; }
[ ! -f "$PUBLISHED" ] || cp "$PUBLISHED" "$out"
printf '%s' "$STATUS"
S
chmod +x "$work/bin/unzip" "$work/bin/curl"

nuspec() {
  printf '<package>\n  <metadata>\n    <id>DragoAnt.A</id>\n    <version>1.2.3-Beta.1</version>\n    <repository type="git" url="u" commit="%s" />\n' "$1"
}
nuspec aaa > "$work/a.nupkg"

expect() { # <name> <exit code> <http status> <published commit> <commit> <text>
  nuspec "$4" > "$work/published"
  code=0
  out=$(PATH="$work/bin:$PATH" STATUS=$3 PUBLISHED="$work/published" sh "$here/check-published.sh" "$5" "$work/a.nupkg") || code=$?
  case "$code $out" in
    "$2 "*"$6"*) echo "ok    $1" ;;
    *) echo "FAIL  $1: exit $code: $out"; failed=1 ;;
  esac
}

expect new 0 404 '' aaa 'is new'
expect re-run 0 200 aaa aaa 'from this commit'
expect other-commit 1 200 bbb aaa 'from commit bbb'
expect published-without-commit 1 200 '' aaa 'from commit unknown'
expect packed-from-another-commit 1 404 '' ccc 'does not name the commit ccc'
expect nuget-down 1 503 '' aaa 'answered 503'

exit "$failed"
