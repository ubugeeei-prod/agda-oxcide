# Review snapshot changes explicitly

Keep the comparison and proposal storage in `lib/snap`. Test code supplies a
local fixture path and a full workspace-relative destination. The regular test
workflow checks exact bytes with the proposal directory unset. `./x snap test`
selects `.tools/snap` and reruns the requested tests so a mismatch can be
reviewed.

Each proposal carries the baseline, including an absent file, and the resulting
bytes. The review command shows bounded line context with terminal-safe output.
Acceptance compares the current baseline, then atomically publishes one selected
snapshot. Source files and tests can be checked after acceptance as usual.

The workflow is inspired by the explicit review in
[Insta](https://insta.rs/docs/quickstart/#reviewing-snapshots). The implementation
uses bundled OxCaml libraries and keeps the repository CLI in `.x/snap`.
