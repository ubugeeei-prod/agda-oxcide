# Check owned feature cases against pinned Agda and agx

The owner asked for `.x/fixtures/owned/features/` to transcribe every
feature of the Agda user manual's language reference as owned conformance
cases. Four lanes write the cases, one per group of chapters. This record
describes how they run: against pinned Agda 2.8.0 as the oracle, and
against agx as a parity gate and a feature matrix. The
[fixtures README](../fixtures/README.md) documents the commands.

## Cases are parsed once into typed values

[`Feature_case`](../verify/feature_case.mli) parses a case's path and bytes
into a value with its chapter, module name, expectation, notes, and the
siblings it imports. The oracle, the Dune rule generator, the parity test,
and the matrix generator all consume that value. A file that does not parse
fails each of them, so a malformed header can never be skipped as an
unknown case.

- Chapters are `chNN_<chapter>` in the manual's reading order, and cases are
  `exNN_<case>.agda`. Agda rejects a name part that starts with a digit (it
  is a literal) or that is a keyword, hence the `ch` and `ex` prefixes and
  the fused directory names such as `ch08_datatypes`. The parser knows all
  50 chapters and rejects a directory whose number and name disagree.
- The header is the block of `--` lines right after any pragmas. `feature`
  and `expect` appear once, `agda-error` once exactly for `expect: reject`,
  and `note` any number of times. The four lanes wrote explanations in
  different places: inside the block, after it, or after the `module` line.
  The parser therefore treats every other comment as free text, including
  wrapped prose that begins with `word:`, but rejects an unknown compound key
  such as `agda_error:`. A misspelled `feature` or `expect` still fails as
  missing. The first explanation becomes the case's description.
- A case may import only cases of its own chapter. The parser records those
  imports, and the dependency closure is the set of files a check may read.
  An import of a name that is no case, such as a deliberately missing
  module, is left for Agda and agx to report.

## The oracle checks each case in a private copy

Agda 2.8.0 has no option to place interface files elsewhere, and with
`--no-libraries` it writes them beside the sources. The oracle copies each
case and its sibling closure into a fresh directory, runs
`agda --no-libraries -i <copy> <case>`, rewrites the copy's paths in the
output to `.x/fixtures/owned/features/`, and removes the copy. This keeps
the tree clean, keeps concurrent checks from sharing interface files, and
enforces the declared imports: a case that reads another chapter fails.

Exit 0 is acceptance and exit 42 with the `agda-error` text is the expected
rejection. Any other status, a signal, or a timeout after 300 s is an
infrastructure failure, never a pass. The oracle checks that `agda` is the
single version that `manifest.json` names, so the unpinned Agda 2.9.0 that
some checkouts carry under `.tools/agda` fails instead of producing a
different oracle. At most `--jobs` processes (default 4) run at once
because the machines that run the oracle are often heavily loaded.

## agx runs per case through generated Dune rules

`verify feature-rules` prints one rule per case into
`.x/fixtures/feature_rules.inc`, and `.x/fixtures/features/dune` includes it
with `dynamic_include`. Each rule depends on the case, its sibling closure,
agx, and the test runner, and writes the case's outcome. Adding a case adds
its rule, and editing one reruns only the cases that import it. The
generator runs from the case inventory alone, so its output is loaded below
`.x/fixtures` without the cycle that made the self-check rules live at the
root.

A run is bounded to 60 s, as in d850f3a. A timeout, signal, usage error, or
I/O failure fails the rule, so Dune never caches an incomplete check as an
outcome. Exit 0 is accepted, exit 1 is rejected or, when the first
diagnostic says `unsupported`, unsupported, and exit 3 is exhausted. The
first diagnostic line is kept with the case path made relative to the
include root, metavariable numbers erased, and a 200-byte bound.

One rule per chapter applies the parity gate and compares the chapter's
outcomes with `.snap/feature_<chapter>.snap`. The gate is in this cheap
step, not in the per-case rule, so editing the known list does not rerun
agx. Per-chapter snapshots keep the four lanes from editing the same
baseline.

## Wrong acceptances fail unless listed with their fix

agx accepting a module that pinned Agda rejects is a soundness or parity
bug, and it fails the gate. Some such bugs were known and being fixed when
the cases landed: positivity across mutual data, the index occurs check,
stale types in with-abstraction, pattern-fragment metavariables, and
`BUILTIN` validation. To keep `main` green without hiding them,
`.x/fixtures/feature_known_wrong_acceptances.txt` lists each such case as
`<path>: <owner>: <rule>`, naming the lane that tracks the fix. The list is
regenerated against the current agx before each push: at 06fcc313 it holds
22 cases. A listed case that agx stops accepting
also fails, like an unexpected pass, so the entry is removed with the fix.
The matrix shows listed cases in their own column and section, and never
counts them as passes.

## The matrix is generated, not gated

`./x feature-matrix` writes `.x/fixtures/owned/features/README.md` and every
chapter README from the headers, explanations, snapshots, and known list.
The lanes had written chapter READMEs in two formats; the generated one gives
every chapter a numbered list with one line per case and agx's outcome. It is not a test: four lanes
add cases concurrently, and a gated table with a totals row would conflict
on every rebase. The snapshots are the gated record; the matrix is
regenerated from them at milestones.

## Open questions

- The `agda-error` check is a substring of Agda's output, not a structured
  error name. Agda 2.8.0 prints error names only for some errors.
- The oracle copies the sibling closure for each case. A chapter with deep
  import chains pays for repeated checks of the same siblings.
