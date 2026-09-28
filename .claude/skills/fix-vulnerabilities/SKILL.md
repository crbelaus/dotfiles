---
name: fix-vulnerabilities
description: Triage and fix critical vulnerabilities in Bluelabs services from a GitHub vulnerability scan job, open fix PRs, merge them after approval, and open ozawa deploy PRs. Use when the user shares a vulnerability report/job URL or asks to fix CVEs in Bluelabs repos.
---

Goal: identify, triage and fix critical vulnerabilities in Bluelabs services, then prepare
their deployment. The flow has three human checkpoints (marked 🛑). Never move past
a checkpoint without explicit approval in the conversation.

## Context

- Repos live on GitHub as `bluelabs-eu/<repo>` and are cloned locally under a shared parent
  directory (`<repos-dir>/<repo>`). Ask the user for `<repos-dir>` at the start and reuse it
  for the whole run.
- Use `jj` if the repo has a `.jj/` directory, otherwise `git`. Always non-interactive (`--no-pager`, no editors).
- Go services derive from the `bluelabs-eu/go-service-base` template. Merging a change in the
  template triggers a workflow that opens an update PR in every downstream service.
- Deployments are managed in `bluelabs-eu/ozawa` (helmfile).

## Permissions

Invoking this skill explicitly authorizes, **for the repos involved in this run only**:
creating branches, committing, pushing, opening PRs, replying to review comments, and
(after the corresponding 🛑 approval) merging. It does **not** authorize force-pushing,
rewriting existing history on shared branches, deploying, or touching unrelated repos.

## Progress tracking

Keep a running status table and show it at every checkpoint:

| Service | CVEs | Fix | PR | CI | Review | Merged | Release | Ozawa PR |
|---------|------|-----|----|----|--------|--------|---------|----------|

## Step 1: Analyze the vulnerability report

Before starting, make sure you have both of these, asking for whichever is missing in a single question:
- The GitHub Actions job/run URL with the vulnerability report.
- `<repos-dir>`: the parent directory where Bluelabs repos are cloned (e.g. `~/Developer/bluelabs`).
  Check that it exists.

Fetch the logs with `gh` (e.g. `gh run view <run-id> -R bluelabs-eu/<repo> --log`, or
`--job <job-id> --log`).

Produce, for each CVE: ID, severity, affected package, installed version, fixed version,
and affected services. Then group by fix:
- **Go toolchain / shared dependency in Go services** → fix in `go-service-base`.
- **Service-specific dependency** → fix in that service.
- **No fixed version available** → list separately; do not attempt a fix.

🛑 **Checkpoint 1:** present the list and the proposed fix plan. Wait for approval.

## Step 2: Apply the fixes

For each repo to change:
1. Clone it if missing; otherwise fetch and start from the latest default branch
   (`main` or `master`). Don't discard any local uncommitted work — stop and ask if there is any.
2. Create a branch named `fix/<short-description>` (e.g. `fix/bump-go-1.25.3`).
3. Apply the minimal change that fixes the CVE (bump Go version in `go.mod`/Dockerfile/CI,
   bump the dependency, `go mod tidy`, etc.). Don't bundle unrelated upgrades.
4. Verify locally: build and run tests. For Go, run `govulncheck ./...` if available and
   confirm the CVE no longer appears.

Do not update Go services directly for issues that the template fix covers: their fix
arrives via the downstream PRs opened in Step 5.

## Step 3: Publish the fixes

Commit using [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/#summary).
Use one commit per logical change (e.g. Go toolchain bump vs. dependency bump).

Push and open a PR:
- Title: `fix(deps): Bump <package> to <version>`
- Description: `Fix vulnerabilities: <CVE-ID>` with a link per CVE
  (`https://nvd.nist.gov/vuln/detail/<CVE-ID>` or the GHSA advisory URL).

Then monitor until CI is green and the Codex review has posted:
- CI: `gh pr checks <pr> -R <repo> --watch`
- Review comments: `gh pr view <pr> -R <repo> --comments` and
  `gh api repos/<repo>/pulls/<pr>/comments`

Address CI failures and review comments with follow-up conventional commits. For every
review comment, reply in its thread (`gh api repos/<repo>/pulls/<pr>/comments/<id>/replies -f body=...`)
explaining how it was addressed or why it was discarded. If a failure looks unrelated to
the change (flaky test, infra), report it instead of working around it.

## Step 4: Second human verification

🛑 **Checkpoint 2:** once every PR has green CI and no unresolved comments, show the status
table with PR links and a one-line summary of the changes per PR. Wait for approval to merge.

## Step 5: Merge the PRs

Merge each approved PR. The method depends on the PR's origin:

- **PRs we opened (Step 3):** `gh pr merge --squash`. The squash commit message must be a
  Conventional Commit that triggers a release bump: `fix:` (patch) or `feat:` (minor),
  **never `chore:`**, which doesn't bump the version. Squashing uses the PR title as the
  subject, so check the title before merging. If it doesn't comply, set the subject
  explicitly with `--subject "fix(deps): ..."`.
- **Downstream PRs opened by the `go-service-base` workflow:** `gh pr merge --merge`
  (regular merge commit, never squash). This keeps the template's conventional commits in
  each service's history, so they drive the release bump.

- **`go-service-base`:** wait for the downstream update PRs to be opened in the affected
  services. Treat each one like a Step 3 PR (CI green, review addressed). Include them in
  the next checkpoint summary; they need approval before merging too.
- **Services:** merging triggers a build that tags a new semver release. Watch it with
  `gh run watch` / `gh release list -R <repo> --limit 1`.

## Step 6: Third human verification

🛑 **Checkpoint 3:** present the status table with each service's new release version and
release URL. Wait for approval before touching ozawa.

## Step 7: Open ozawa PRs to deploy the new releases

In `bluelabs-eu/ozawa`, one PR per service:
- Title: `chore(<service>): Bump release to <new-version>`
- Description: `Release notes: <github-release-url>`
- Assignee: the human driving this (`--assignee @me`)

Watch CI until the helmfile dry-run passes. Present the final status table with all ozawa PR
links. **Do not merge or deploy** — the human deploys manually.
