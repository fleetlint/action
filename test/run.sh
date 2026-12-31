#!/usr/bin/env bash
# Runs pr.sh and check.sh the way the action does, with the fleetlint on PATH,
# on a repository of its own that always has error findings.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export RUNNER_TEMP=$work INPUT_PATH=. INPUT_SUMMARY=false INPUT_SARIF_FILE=""
unset GITEA_ACTIONS FORGEJO_ACTIONS

git init -q "$work/bare"
cd "$work/bare"
printf 'version: 1\nextends: [fleetlint:minimal]\nfacts: {tier: 1}\n' >.fleetlint.yaml # tier 1 requires hooks, and there are none

fail() {
  echo "$1" >&2
  tail -5 "$work/log" >&2
  exit 1
}

# pr <event> <branch> runs pr.sh without a token.
pr() {
  INPUT_EVENT=$1 INPUT_REF=$2 INPUT_DEFAULT_BRANCH=main FLEETLINT_TOKEN="" "$root/pr.sh" >"$work/log" 2>&1
}
if pr push main; then fail "pr: ran without a token"; fi
grep -q "needs a token" "$work/log" || fail "pr: no message about the token"
pr pull_request main || fail "pr: failed on a pull request"
grep -q "only checks" "$work/log" || fail "pr: a pull request did more than check"
pr push feature || fail "pr: failed on a branch"
grep -q "only runs of main" "$work/log" || fail "pr: a branch did more than check"
echo "pr: refuses to run without a token, and only checks off the default branch"

# check <gate> <fail-on> <annotations>
check() {
  INPUT_GATE=$1 INPUT_FAIL_ON=$2 INPUT_ANNOTATIONS=$3 "$root/check.sh" >"$work/log" 2>&1
}
if check true error false; then fail "gate: passed, though the repository has error findings"; fi
grep -q "^FAIL " "$work/log" || fail "gate: failed without a finding"
check false error false || fail "gate: an onboarding run was gated"
grep -q "not gated" "$work/log" || fail "gate: no message that the run is not gated"
echo "gate: fails at fail-on, except on an onboarding run"

check true never auto || fail "annotations: failed on GitHub"
grep -q '^::' "$work/log" || fail "annotations: none on GitHub"
FORGEJO_ACTIONS=true check true never auto || fail "annotations: failed on Forgejo"
if grep -q '^::' "$work/log"; then fail "annotations: printed on Forgejo"; fi
echo "annotations: auto annotates on GitHub only"
