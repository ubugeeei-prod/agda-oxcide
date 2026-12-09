# Make text guarantees explicit

Add `Text.t` for immutable, validated UTF-8; keep raw source bytes separate.
Borrow scalar-aligned slices as unboxed views, expose explicit byte cursors and
scalar folds, and name units in the API. Equality preserves exact spelling.
Provide typed construction over the owned bounded byte buffer; publishing copies
the used prefix so later mutation cannot affect an immutable value.

Long-lived values detach their selected bytes. Interned misses copy their
spelling rather than retain an entire source. Preserve NUL in text, reject
malformed UTF-8 at validation boundaries, and keep OS and target-language string
semantics separate. Do not add implicit normalization or pretend scalar counts
are grapheme counts. The existing lexer still accepts raw snapshots so malformed
source remains lossless; no extra validation pass is imposed on that hot path.

Reference: https://zenn.dev/mod_poppo/articles/strings-for-new-language
The implementation and tests are original code. The colocated Agda laws model
scalar sequences and borrowed selections; they do not prove native UTF-8
implementation refinement. Native tests independently exercise encoding,
boundaries, storage retention, quotas, and heap allocation.

# Keep development sources hidden and commands short

Move development sources to `.x/`, explicitly included by the root Dune file.
Setup creates the ignored native `./x` symlink. Subsequent tasks require no
explicit opam switch or executable path. Nix is used when available; a machine
without Nix uses its system environment. `--system` remains an explicit override.
An initial Nix or OCaml bootstrap is still required on a fresh checkout; no
platform-specific compiled binary is committed to Git.

The owner explicitly requested `x.ps1`. It only forwards argument arrays and
exit codes, selecting the native task executable or an available bootstrap.
Task logic remains in OxCaml. PowerShell launcher availability does not establish
Windows compiler qualification; the current native compiler matrix is macOS ARM64
and Linux x64/ARM64.

# Handoff boundary

The owner requested a clean pushed checkpoint. Stop new features after the
current verification. Native Cranelift lowering, `agx build` and `agx run`, full
Agda-package compatibility, and specification self-hosting remain unfinished.
Do not infer completion from frontend, test, or specification success.
