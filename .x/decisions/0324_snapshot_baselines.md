# Keep snapshot baselines beside test suites

Store authored baselines in each suite's `.snap/` directory so source and
test files stay easy to scan. Dune includes the hidden directory as
data only. Test dependencies name their baseline files explicitly.

The six existing baseline files moved byte for byte. Review and acceptance
use the repository-relative path, including `.snap/`. Mutation runs build
those baseline files before executing tests in a clean mirror. The reusable
snapshot library still accepts other safe relative paths.

The naming audit requires `.snap` as the immediate parent of each owned
baseline. The evidence recorded by `./x check` includes the baseline hashes
so subsequent edits invalidate dashboard publication from that same record.
