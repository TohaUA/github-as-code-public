# Engine updates

The config repository must use the same engine version in its Go tool pin,
schema headers and generated reusable workflow callers. Dependabot's Go
module update alone cannot do this.

## Activation (required before merging)

This PR depends on https://github.com/TohaUA/github-yaml/pull/66 and requires a **published github-yaml release** that supports
`ci.engine_updates: updatecli`, rendering an engine-only Dependabot ignore.
Do not merge until all of the following are complete:

1. On this PR branch, run `task upgrade -- vX.Y.Z` with the first stable
   release containing the opt-in. Commit all generated changes, including
   new files. Never manually alter the managed Dependabot render hash.
2. Verify that the generated `.github/dependabot.yml` ignores only
   `github.com/TohaUA/github-yaml`, that other Go dependencies remain
   enabled, and that rerunning the upgrade is idempotent. Review schema,
   caller and migration diffs.
3. Owner: configure a dedicated repository-scoped `UPDATECLI_TOKEN`
   secret (Contents, Pull requests and Workflows write permissions).
   A dedicated GitHub App installation token scoped to the repository is
   preferred if minted at runtime; adapt the token step in this workflow
   accordingly. A fine-grained PAT scoped only to this repo is a fallback.
   Do not reuse state/apply credentials. Generated caller updates require
   write access to workflow files, and a default GITHUB_TOKEN may suppress
   downstream PR events or require manual approval. No credential or
   permission change is part of this PR.
4. Verify the existing PR validation/plan CI for the upgraded configuration.
   Enable the workflow only via merge of this prepared PR. Dry-run on main
   should either preview a higher stable version or return no change.
   Review the first actual Updatecli PR for all generated files and plan
   CI; never run apply manually as part of the updater.

## Automated flow

A weekly run (or dispatch on main) fetches stable GitHub releases and lets
Updatecli open a dedicated PR for `task upgrade -- vX.Y.Z`. The target
rejects malformed versions, prereleases, downgrades, dirty checkouts and
missing activation. Dry-run only reports a version change; apply mode
runs the local upgrade/validation on Updatecli's PR branch, not on main,
and captures tracked and newly generated files. No infrastructure plan,
state access or deployment is part of the updater itself; the existing
PR CI handles plan review. Updatecli automerge is disabled.
