# Engine updates

The config repository opts into centralized Updatecli engine upgrades with
`ci.engine_updates: updatecli`. The engine owns the reusable workflow,
Updatecli manifest, upgrade target and generated thin caller. Do not maintain
copies of those components here.

## Activation (required before merging this draft)

1. Wait for a **stable github-yaml release** containing
   [engine PR #66](https://github.com/TohaUA/github-yaml/pull/66). The currently
   pinned v0.5.1 engine does not recognize this opt-in.
2. On this PR branch, run `task upgrade -- vX.Y.Z` with that published
   release. Review and commit **all** resulting changes, including the Go pin,
   schema headers, migrations, generated pinned Updatecli caller, and
   generated `.github/dependabot.yml`. The latter must exclude only the
   github-yaml engine dependency, retaining ordinary Go dependency updates.
   Do not hand-edit generated files or their render hashes. Repeating the
   upgrade must be idempotent.
3. Owner: supply a dedicated repo-only `UPDATECLI_TOKEN` Actions secret
   with Contents, Pull requests and Workflows write permissions. Use a
   narrowly scoped bot credential; do not reuse any state or apply
   credential. Updating generated workflow callers needs Workflows write
   permissions, and using the default workflow token can prevent subsequent
   PR CI events. No token creation or permissions change is part of this PR.
4. Review the existing PR validation and plan CI with no unexpected drift.
   Enable scheduled updates only after the activated PR is reviewed and
   merged. Check the first Updatecli PR contains all generated upgrade
   changes; Updatecli must not merge or deploy independently.

The centralized updater is expected to detect stable published versions,
reject downgrades, run the offline `task upgrade` sequence on a dedicated
PR branch, and open a pull request. The existing plan/approval workflow
continues to govern infrastructure changes.
