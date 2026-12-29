# Contributing to DragoAnt

Thank you for helping. This guide applies to every DragoAnt repository that does not ship its own `CONTRIBUTING.md`; a repository's own guide wins where the two differ.

## Before you start

New here? Issues with the label [`good first issue`](https://github.com/search?q=org%3ADragoAnt+label%3A%22good+first+issue%22+state%3Aopen&type=issues) are small, say where to look, and are open for questions.

- **Small fixes** (typos, docs, an obvious bug) — open a pull request directly.
- **Anything larger** — open an issue first so the approach can be agreed before you write the code.
- **Security issues** — report them privately, see [SECURITY.md](./SECURITY.md).

## Build and test

A plain clone builds: no submodules, nothing from a private feed.

```sh
git clone https://github.com/DragoAnt/<repository>.git
```

Install the .NET SDK pinned in the repository's `global.json`, plus the runtimes of every target framework the projects list. `global.json` also selects Microsoft.Testing.Platform v2 as the test runner, so `dotnet test` takes the `.slnx` solution with `--solution`. From the repository root, run the same steps as CI:

```sh
dotnet restore
dotnet build -c Release --no-restore
dotnet test --solution <Name>.slnx -c Release --no-build
```

Tests are xUnit v3 projects named `*.Tests`; the kit wires the test platform, coverage and reports into them. CI runs these steps through the shared [`dotnet-build.yml`](https://github.com/DragoAnt/.github/blob/main/.github/workflows/dotnet-build.yml) workflow, which also gates on coverage where the repository sets a threshold.

### Shared build settings

Every repository builds with the settings of [DragoAnt.Build.Sdk](https://github.com/DragoAnt/Build.Sdk). Look at the root, or at `src/`, to see how a repository gets them:

| You see | It means | A newer version |
| --- | --- | --- |
| `DragoAnt.Build.Sdk` in `global.json` | the SDK package, downloaded while the projects load | change the version in `global.json` |
| a folder `.toolkit/` or `.mskit/` | the same settings as plain files, from before the SDK; these repositories move to the package | leave it as it is, and never edit it by hand |

The settings of the repository itself are in `Directory.Build.props` (target frameworks), `Directory.Version.props` (the next release's `VersionPrefix`) and `Directory.Packages.props` (package versions).

## Pull requests

- Branch from the default branch and target it.
- Add or update tests for every behavior change, and a regression test for every bug fix.
- Keep the build warning-free.
- Update the README (and the package README, if the repository has one) when usage changes.
- Keep a pull request to one topic; unrelated clean-ups go in their own pull request.
- The `ci` workflow must pass.
- The default branch takes changes only through a pull request, from maintainers too.

## Releases

Maintainers publish packages to nuget.org by creating a GitHub release whose tag is the package version (`v1.2.3` or `v1.2.3-beta.1`); the kit takes the version from the tag. Never push packages by hand.

## Code of conduct

Everyone taking part follows the [Code of Conduct](./CODE_OF_CONDUCT.md).
