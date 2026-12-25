# Engine updates

This config repository opts in to the engine's updater with
`ci.engine_updates: updatecli`. The engine owns everything else: the
reusable workflow, the release discovery, the upgrade run, the checks and
the generated caller. Nothing of it is copied here. The engine's
[Engine updates](https://github.com/TohaUA/github-yaml/blob/main/docs/ci.md#engine-updates)
page is the reference; this file is only what this repository has to do.

Until the steps below are done, this pull request stays a draft: the pinned
engine v0.5.1 does not know `ci.engine_updates`, so this branch is not
expected to pass CI before step 2.

## Activation

1. **Wait for the release.** A stable github-yaml release that contains
   [engine PR #66](https://github.com/TohaUA/github-yaml/pull/66) must be
   published. No version is named here on purpose: use the one that is
   actually released.
2. **Upgrade on this branch.** Run `task upgrade -- vX.Y.Z` with that
   release and commit everything it changes: `go.mod`, `go.sum`, the
   `$schema` headers and migrations, the three existing callers, the new
   `.github/workflows/updatecli-engine.yml`, and `.github/dependabot.yml`,
   which must now ignore `github.com/TohaUA/github-yaml` and nothing else.
   Do not edit a managed file or its header by hand.
3. **Check it.** `task upgrade -- vX.Y.Z` a second time changes nothing,
   and `task validate` passes. From that release on, `validate` itself fails
   if the opt-in, the caller and the Dependabot ignore disagree.
4. **Create the update App** (owner). A GitHub App used for nothing else,
   installed on this repository only, with repository permissions Contents,
   Pull requests and Workflows: read and write. Do not reuse the read or
   write token or any state credential, and do not use a personal token.
5. **Create the environment `engine-update`** (owner), with `main` as its
   only deployment branch, and store there:
   - `GHYAML_UPDATE_APP_KEY`: the App's private key. It must exist **only**
     as a secret of this environment; the updater refuses to run while it is
     also a repository secret.
   - `GHYAML_UPDATE_APP_CLIENT_ID`: the App's client ID (here or as a
     repository secret).
6. **Review this pull request's plan.** It must show no infrastructure
   change. Only then mark it ready and merge it.
7. **Canary.** Dispatch the `engine-update` workflow on `main` once. With no
   newer release it reports that there is nothing to do. On the next real
   release, confirm the points under "Each update" on its pull request
   before trusting the schedule.

## Each update

The updater runs weekly. For a new stable release it opens one pull request
from `engine-update/<version>` with the whole upgrade.

- The pull request is opened by the update App, not by the owner, so its
  first CI run fails the owner check and gets no secret. That is expected.
- Review the diff: `go.mod`, `go.sum`, the callers,
  `.github/dependabot.yml` and the config files' headers and migrations,
  nothing else.
- Close and reopen the pull request. That run is yours and plans normally.
- Merge only a plan without unexpected changes. Nothing merges or applies
  by itself.
- To change the upgrade, push to its branch: the updater never overwrites
  commits it did not write. Closing the pull request declines that release.

When the first update pull request is merged, the older Dependabot pull
request for the engine is obsolete: close it, do not merge it instead.

## Opting out

Remove `engine_updates` from `github-yaml.yaml` (or set `dependabot`) and
run `task upgrade -- <the current version>`. The caller and the ignore are
removed and Dependabot updates the engine again.

## This repository

Scope `public`: every updater job runs on `ci.runner`, a GitHub-hosted
runner. The updater reads no state and no plan; the patch it uploads
between its jobs holds only lines of files this public repository already
holds.
