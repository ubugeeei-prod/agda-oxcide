# Snapshot tests

Use `Snap.check` to compare output with a colocated file byte for byte. Add the
fixture to the test's Dune `deps`. Pass its visible test path as `file` and its
repository-relative path as `path`.

```ocaml
Snap.check ~file:"rich.snap" ~path:"lib/diag/rich.snap" rendered
```

Run the ordinary test suite to check the fixtures. To update a snapshot, collect
a proposal and review it before accepting the selected path.

```sh
./x snap test @lib/diag/runtest
./x snap review lib/diag/rich.snap
./x snap accept lib/diag/rich.snap
./x test
```

The collection run fails on a mismatch and writes its proposal under
`.tools/snap`. Use `./x snap list` to see pending paths and `./x snap reject
PATH` to remove a proposal. Acceptance checks the saved baseline against the
current file and publishes the new bytes with a same-directory rename. Keep
edits to one snapshot serialized with acceptance.
