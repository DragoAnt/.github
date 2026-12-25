#!/bin/sh
# Runs check-repositories.sh on made-up checkouts.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
template=$here/../workflow-templates/dotnet-release.yml
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failed=0

repository() {
  mkdir -p "$work/$1/.github/workflows" "$work/$1/src"
  : > "$work/$1/src/$1.slnx"
  echo 'name: ci' > "$work/$1/.github/workflows/ci.yml"
  cp "$template" "$work/$1/.github/workflows/release.yml"
}

expect() { # <repository> <exit code> <stdout>
  code=0
  out=$(sh "$here/check-repositories.sh" "$template" "$work/$1" 2> /dev/null) || code=$?
  if [ "$code" = "$2" ] && [ "$out" = "$3" ]; then echo "ok    $1"; else
    echo "FAIL  $1: exit $code, expected $2"; echo "$out"; failed=1
  fi
}

shared='dotnet-release.yml@main$'

repository same
expect same 0 ''

repository inputs
sed -i "/$shared/a\\    with:\\n      solution: src/A.slnx\\n      coverage-threshold: 70\\n      package-tests: test/*/*.csproj" "$work/inputs/.github/workflows/release.yml"
grep -q 'package-tests: test' "$work/inputs/.github/workflows/release.yml"
expect inputs 0 ''

repository crlf
sed -i 's/$/\r/' "$work/crlf/.github/workflows/release.yml"
expect crlf 0 ''

repository other-input
sed -i "/$shared/a\\    with:\\n      configuration: Debug" "$work/other-input/.github/workflows/release.yml"
expect other-input 1 'other-input: release.yml is not the caller template'

repository api-key
sed -i 's/secrets.NUGET_USER/secrets.NUGET_ORG_API_KEY/' "$work/api-key/.github/workflows/release.yml"
expect api-key 1 'api-key: release.yml is not the caller template'

repository no-files
rm -r "$work/no-files/.github"
expect no-files 1 'no-files: no .github/workflows/ci.yml
no-files: no .github/workflows/release.yml'

repository second-push
echo '      run: dotnet nuget push x.nupkg' > "$work/second-push/.github/workflows/pre_release.yaml"
echo '      uses: NuGet/login@v1' > "$work/second-push/.github/workflows/beta.yml"
expect second-push 1 'second-push: beta.yml pushes packages
second-push: pre_release.yaml pushes packages'

mkdir "$work/no-solution"
expect no-solution 2 ''

exit "$failed"
