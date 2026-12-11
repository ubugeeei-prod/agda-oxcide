# Re-checking after an edit agrees with a fresh check

When an open document or a watched file changes, `Sync.refresh_dependents`
re-checks an open document only if the paths its last check loaded include
the changed one (`Document_imports.affected`). Every other document keeps
its last diagnostics. Two properties make this right: no document that
needs a new verdict is skipped, and only importers of the changed module
are re-checked. This record proves both for a model and adds a randomized
differential test.

## What is proved

[`document_imports.agda`](../../agda-oxcide/lsp/document_imports.agda),
module `Recheck`, models a check as a program that loads texts by path and
ends in a verdict, so the paths it records are exactly the texts it reads.
An early failure that stops loading is a program that reads fewer paths.

- `unread-stable`: if a check never loaded path `c`, changing the text at `c`
  changes neither its verdict nor its recorded paths.
- `refresh-fresh`: if every cached result is the result of checking the old
  texts, re-checking exactly the documents whose recorded paths contain `c`
  makes every cached result the result of checking the new texts. A
  re-check after an edit gives the same verdicts as a fresh check.
- `refreshed-imports`: for checks that load a module's text and then check
  the modules it imports, within a nesting bound, a check that loaded `c`
  belongs to a module that reaches `c` through imports (`Reaches`). Only
  the edited module and its direct and transitive importers are re-checked.

## What is tested

`sync_test.ml` ("sync re-check differential") opens five modules in a
random order: `B` imports `A`, `C` imports `B`, `E` imports `A` and `D`,
all through their in-memory texts. Each of 40 sessions then makes 12 edits,
each replacing one module with a variant that checks, fails, renames its
export, or drops its imports. After every edit:

- every document's last published diagnostics equal those a fresh session
  publishes after opening the current texts in import order;
- every republished document is the edited one or imports it, directly or
  transitively, before or after the edit;
- every other document whose fresh diagnostics changed was republished.

All passed. A mutant that refreshes every document with any recorded path
fails the second check; a mutant that never refreshes is caught by the
existing transcript snapshot. No divergence was found.

## Scope

The proof is a specification proof about a model with abstract texts,
verdicts, and judgement. It omits search roots, overlays, disk refusals,
the `Exhausted` dependency set, and budgets, and assumes a check depends on
nothing but the texts it records. The test is executable conformance
evidence for `Sync`, `Document_imports`, and `Workspace` on the generated
sessions. Neither is a refinement proof of `Sync.refresh_dependents`.
