# DragoAnt/.github

Organization defaults for every DragoAnt repository.

| Path | What it does |
| --- | --- |
| [profile/README.md](./profile/README.md) | The organization's front page on GitHub. |
| [CONTRIBUTING.md](./CONTRIBUTING.md), [SECURITY.md](./SECURITY.md), [CODE_OF_CONDUCT.md](./CODE_OF_CONDUCT.md), [SUPPORT.md](./SUPPORT.md) | Default community health files, shown in any repository that has none of its own. |
| [.github/ISSUE_TEMPLATE](./.github/ISSUE_TEMPLATE), [.github/pull_request_template.md](./.github/pull_request_template.md) | Default issue forms and pull request template. |
| [.github/workflows/dotnet-build.yml](./.github/workflows/dotnet-build.yml) | Reusable workflow: restore, build, test, coverage, pack. |
| [.github/workflows/dotnet-release.yml](./.github/workflows/dotnet-release.yml) | Reusable workflow: version from the release tag, then build, test and pack. |
| [nuget-push](./nuget-push/action.yml) | Action: nuget.org Trusted Publishing login and push. |
| [.github/workflows/repositories.yml](./.github/workflows/repositories.yml) | Weekly check that every repository still uses the shared workflows. |
| [workflow-templates](./workflow-templates) | `ci` and `release` starters on each repository's **Actions → New workflow** page. |

## Reusable workflow `dotnet-build.yml`

Restores, builds and tests a .NET solution on Linux, Windows and macOS, on Microsoft.Testing.Platform, writes a test table and a coverage summary to the job summary, and uploads the `test-results-<system>`, `coverage-<system>` and (with `pack: true`) `packages` artifacts. It needs only `contents: read`.

```yaml
jobs:
  build:
    uses: DragoAnt/.github/.github/workflows/dotnet-build.yml@main
    with:
      version: 0.0.0-ci.${{ github.run_number }}
      coverage-threshold: 70
```

| Input | Default | Meaning |
| --- | --- | --- |
| `solution` | single `*.slnx`, else `*.sln`, at the root | Solution or project to build. |
| `dotnet-version` | `8.0.x`, `9.0.x` and `10.0.1xx` | Extra SDKs, one per line, on top of the SDK pinned in `global.json`. |
| `global-json-file` | `global.json` | Ignored when absent. |
| `configuration` | `Release` | Build configuration. |
| `version` | empty | Passed as `-p:Version`; empty leaves versioning to the repository. |
| `test-arguments` | xUnit v3 TRX + JUnit reports, Cobertura coverage | Extra `dotnet test` arguments. JUnit files feed the test table. |
| `test-timeout` | `15m` | Stops the tests and fails after this time. |
| `coverage-threshold` | `0` | Minimum merged line coverage in percent; `0` only reports. |
| `coverage-assembly-filters` | `-*.Tests;-*.Tests.*;-*.Benchmarks` | ReportGenerator assembly filters. |
| `pack` | `false` | Pack and upload the `packages` artifact. |
| `package-tests` | empty | Glob of test projects outside the solution, run after the pack against the packed packages: `-p:Version` and the packages folder as a source. Needs `version` and `pack: true`. |
| `systems` | Linux, Windows and macOS | Runner labels as a JSON array. Every one builds and tests; the first one packs. |
| `runs-on` | empty | One runner label instead of `systems`, for a caller with a matrix of its own. |
| `timeout-minutes` | `30` | Job timeout. |

Callers reference `@main`, not a commit: a fix is made once, CI builds exactly like a release, and the reference cannot vanish. The third-party actions inside are pinned to a commit SHA.

## Publishing to nuget.org

Create a GitHub release whose tag is the version: `v1.2.3`, or `v1.2.3-beta.1` with **Set as a pre-release** ticked. `release.yml`, the same file in every repository, then:

1. logs in to nuget.org, so a missing policy fails before the tests;
2. calls `dotnet-release.yml`: checks the tag, builds and tests on every system, and packs with that version. A failed test on one of them stops the release. The commit of a stable release must be on the default branch; a pre-release may be tagged on any branch;
3. pushes the packages. It fails when nuget.org has the version already; only a re-run of the same release skips what it pushed before, so **Re-run failed jobs** finishes a half push.

Only `solution`, `coverage-threshold`, `package-tests` and `test-arguments` may be added to the `build` job, under `with:`.

The login and push jobs cannot move into the reusable workflow: nuget.org compares the token's `job_workflow_ref` with the repository and workflow file of the policy, and for a reusable workflow that claim names this repository. That is why they share the `nuget-push` action instead.

There is no API key and no fallback to one. The owner sets up once:

- **This repository**: a ruleset for `main` that blocks force pushes and deletion and requires a pull request. Every repository builds and publishes with what is on `main` here.
- **Organization**: the secret `NUGET_USER` with the nuget.org user name of the person who creates the policies, visible to the public repositories.

And for each repository:

1. **Settings → Environments → New environment** `nuget` with a `v*` tag deployment rule. A required reviewer is asked twice per release, for the login and for the push.
2. **nuget.org → Trusted Publishing → Add policy**:

   | Field | Value |
   | --- | --- |
   | Package owner | `DragoAnt` |
   | Repository Owner | `DragoAnt` |
   | Repository | the repository's name |
   | Workflow File | `release.yml` |
   | Environment | `nuget` |

The [repositories](./.github/workflows/repositories.yml) workflow fails with one line per repository that has a solution but no `ci.yml`, a `release.yml` that differs from the template, or another workflow that pushes packages. GitHub pauses scheduled workflows after 60 days without activity in this repository; start it by hand from **Actions** then.

## License

[MIT](./LICENSE)
