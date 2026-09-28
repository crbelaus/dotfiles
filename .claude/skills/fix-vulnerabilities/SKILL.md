---
name: fix-vulnerabilities
description: Triage and fix critical vulnerabilities
---

Goal is to identify, triage and fix critical vulnerabilities in Bluelabs services.
All bluelabs repos are cloned under `~/Developer/bluelabs/<repo>` and live on GitHub
as `bluelabs-eu/<repo>`.

The `git` cli is always available, but it's preferred to use `jj` instead if possible.

## Step 1: Find and analyze the vulnerability report

The user should have provided a GitHub job URL with the vulnerability report (ask for it if this is not the case).

Read the vulnerability report output to produce a list of CVEs and affected services.
Present this to the human and wait for the first approval before continuing.

## Step 2: Apply the fixes

Ensure that the affected services are cloned locally. Clone those that are missing and refresh
the existing ones so they track the main (or master, depending on the service) branch.

Apply the required fixes in the services. In the case of Go services they are all derived from
the `bluelabs-eu/go-service-base` template, so if a CVE affects either a particular Go version
or a general dependency it's best to update the template and rebase descendant services (instead
of updating the services directly).

## Step 3: Publish the fixes

Commit the fixes using [conventional-commits](https://www.conventionalcommits.org/en/v1.0.0/#summary).
Use your best judgment to decide wheter to use a single or multiple commits.

Once commited, push the fixes and open a PR along the lines on:
- Title: `fix(deps): Bump <package|dependency|library> version`
- Description: `Fix vulnerability issues from <CVE>.` (if possible include a link to the CVE page)

After opening the PR keep an eye on both the CI status and the Codex review.
Address any CI failures or review comments with follow-up commits (still using conventional-commits),
When addressing a review comment post a message explaining how it was handled or why it was discarded.

## Step 4: Second human verification

Once all the PRs are in place with green CI and no outstanding comments, present a summary
to the human, including: service name, PR link, applied changes.

The human will take a look at the PRs manually and decide if you can continue or not.

## Step 5: Merging the PRs

After receiving the human approval, merge the PRs. This will produce different outcomes:
- In `go-service-base` this will trigger a workflow that opens a new PR in each of the downstream
  services to update them.
- In most services this will trigger a new build that tags a new release using semantic versioning.

## Step 6: Third human verification

Present a summary of updated services and resulting versions after triggering the new release.
The human will take a look at this, verify everything is OK and then allow you to continue.

## Step 7: Create ozawa PRs to deploy the new releases

After receiving human approval, create PRs to deploy the updated services:
- Title: `chore(<service>): Bump release to <new-version>`
- Description: `Release notes: <link-to-github-release>`
- Assignee: the human that is driving this

Keep an eye on the CI to ensure that the helmfile dry-run works fine without errors. Present
a summary to the human with all the opened PRs. They will take a look and deploy the services
manually.
