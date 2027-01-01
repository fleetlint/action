# fleetlint action

Runs [fleetlint](https://fleetlint.org) in GitHub Actions (and Gitea or Forgejo Actions): installs a verified release, annotates every finding, writes the report into the job summary and fails the step at the severity you choose.

## Quickstart

Add this as `.github/workflows/fleetlint.yml`:

```yaml
name: fleetlint
on: [push, pull_request]
permissions:
  contents: read
jobs:
  fleetlint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          persist-credentials: false
      - uses: fleetlint/action@v0.4.0   # or its commit SHA; Renovate keeps it current
```

## Inputs

| Input | Default | |
|---|---|---|
| `pr` | `false` | on runs of the default branch, also propose changes as a pull request (below) |
| `token` | `${{ github.token }}` | the token `pr` opens the pull request and pushes with |
| `version` | `v0.13.1` | fleetlint release to install, such as `v0.9.0`, or `latest`; the default is the release this version of the action was tested with |
| `path` | `.` | directory to check, relative to the workspace; a subproject's directory checks that subproject only, with the configuration at the repository's root (fleetlint v0.12.0 and newer) |
| `fail-on` | `error` | lowest severity that fails the step: `error`, `warning`, `info`, `never` |
| `annotations` | `auto` | one annotation per finding, on the file and line when the finding has them (needs `jq`, which GitHub's runners have); `auto` is on for GitHub and off for Gitea and Forgejo, which print workflow commands into the log instead |
| `summary` | `true` | the Markdown report in the job summary |
| `sarif-file` | | also write SARIF to this path |
| `verify` | `auto` | `auto`: the cosign signature of `checksums.txt` when `cosign` is on PATH, otherwise the checksum only; `cosign`: require the signature; `checksum`: checksum only |

The output `version` is the release that ran.

## Code scanning

```yaml
    permissions:
      contents: read
      security-events: write
    steps:
      - uses: actions/checkout@v7
      - uses: sigstore/cosign-installer@v4   # optional: verify the release signature
      - uses: fleetlint/action@v0.4.0
        with:
          fail-on: never
          sarif-file: fleetlint.sarif
      - uses: github/codeql-action/upload-sarif@v4
        with:
          sarif_file: fleetlint.sarif
```

## Pull requests

Every run checks. With `pr: true`, a run of the default branch also proposes changes as a pull request on the repository the workflow runs in, with the run's own token:

- A repository without a `.fleetlint.yaml` gets the onboarding pull request (`fleetlint init --pr`: the configuration, with the report as its description). That run is not gated: the repository has not adopted a configuration yet.
- One that has it gets the mechanical fixes of its default branch (`fleetlint fix --apply --pr`: committed on `fleetlint/fixes`, the open pull request updated on every run), and the run is gated as usual.

Runs of pull requests and of other branches only check, so one workflow serves both. The working tree of the job is not changed, so it does not matter that the default branch is protected. A schedule keeps the fixes pull request current between pushes.

```yaml
name: fleetlint
on:
  push:
  pull_request:
  schedule:
    - cron: "0 6 * * 1"
permissions:
  contents: write
  pull-requests: write
jobs:
  fleetlint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          persist-credentials: false   # fleetlint pushes with the token itself
      - uses: fleetlint/action@v0.4.0
        with:
          pr: true
```

- On GitHub, *Allow GitHub Actions to create and approve pull requests* must be on (repository or organization settings, Actions, General).
- A pull request opened with the run's `GITHUB_TOKEN` starts no workflows, so its checks do not run until someone pushes to it. Pass a token of a GitHub App (`actions/create-github-app-token`) or a fine-grained token with *contents* and *pull requests* write access as `token:` when the checks should run.
- The commit is authored by `github-actions[bot]` unless the job sets `GIT_AUTHOR_NAME` and `GIT_AUTHOR_EMAIL`.
- In Gitea and Forgejo Actions the same step works: fleetlint takes the instance and its API from the job (`GITHUB_SERVER_URL`, `GITHUB_API_URL`), `github.token` is the instance's token, and the commit is authored by the instance's Actions user (`forgejo-actions` or `gitea-actions`).
- `pr` needs fleetlint 0.9.0 or newer.

## Gitea and Forgejo

The action is plain bash and `curl`, so it runs on Gitea and Forgejo runners. Name it by its full URL, since Forgejo resolves a short `uses:` against its own default actions instance:

```yaml
# .forgejo/workflows/fleetlint.yml (Gitea: .gitea/workflows/)
on: [push, pull_request]
jobs:
  fleetlint:
    runs-on: ubuntu-latest
    steps:
      - uses: https://data.forgejo.org/actions/checkout@v4
        with:
          persist-credentials: false
      - uses: https://github.com/fleetlint/action@v0.4.0
```

- The runner needs `bash`, `curl` and `tar`.
- The report goes into the job summary, which Forgejo shows from v17 with runner v13.2. Annotations are off (`annotations: auto`): neither forge shows them.
- There is no code scanning, so leave `sarif-file` empty.
- `pr` works with the job's own token. On Forgejo 17 it can push and open pull requests on the repository it runs in without further settings.

Tested on Forgejo 17.0 with runner 13.2 (check, job summary, the onboarding and the fixes pull request, and a second run updating it). Gitea runs the same commands but is not tested.

## Architecture

`action.yml` is a composite action: it passes the inputs as environment variables to three bash scripts, so nothing is built and the code that runs is the code in the tag.

- `install.sh` downloads the fleetlint release for the runner, verifies it and puts it on PATH.
- `pr.sh` opens or updates the pull request, on runs of the default branch with `pr: true`.
- `check.sh` writes the annotations, the job summary and the SARIF file, then fails the step at `fail-on`. An onboarding run skips that last part.

## Releases

The action has its own versions (semantic versioning, [CHANGELOG.md](CHANGELOG.md)), independent of fleetlint's. Each pins a fleetlint release as the `version` default; Renovate bumps it, and a release of the action follows. Pin the action by tag or commit SHA and override `version` to run another fleetlint release. Tags and releases are immutable.

| Action | Installs by default | Needs |
|---|---|---|
| v0.4.0 | fleetlint v0.13.1 | `pr`: fleetlint 0.9.0 or newer |
| v0.3.0 | fleetlint v0.12.0 | `pr`: fleetlint 0.9.0 or newer |
| v0.2.0 | fleetlint v0.11.0 | `pr`: fleetlint 0.9.0 or newer |
| v0.1.0 | fleetlint v0.9.0 | `pr`: fleetlint 0.9.0 or newer |

## Contribute

See [CONTRIBUTING.md](CONTRIBUTING.md).
