# Contributing

## Setup

`mise install` installs the pinned tools ([mise](https://mise.jdx.dev)), and `prek install` turns on the commit hooks. The tests also need `git` and `jq`.

```sh
make check          # lint, test, secrets, fleetlint; what the check workflow runs
make check-fast     # without the secret scan
```

The test workflow also runs the action itself on Linux, macOS and Windows.

## Making a change

- One concern per pull request, against `main`. Open an issue first for a new input or a change to an existing one.
- A change users notice gets a line under `[Unreleased]` in CHANGELOG.md. The inputs and the output are the action's interface.
- The scripts run on macOS's bash 3.2 and on Windows' Git Bash too.
- Commits follow Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`).

## Reporting a vulnerability

See [SECURITY.md](SECURITY.md); do not open a public issue.
