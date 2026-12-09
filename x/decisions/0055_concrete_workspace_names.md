# Group text primitives and simplify workflow ownership

Group source storage, byte-string construction, canonical spellings, byte search,
UTF-8, and position conversion under `lib/text/`. They share the `agx-text`
package while retaining separate public libraries and explicit dependencies.
The paths `text/build` and `text/intern` expose their domain without ambiguous
top-level `builder` and `interner` names.

Put the executable in `cli/` and reusable workflow libraries directly in
`check/`, `format/`, `lint/`, `prove/`, `lsp/`, and `workspace/`. Remove `apps/`
and `services/` without replacing them with another wrapper directory. The owner
also rejected `agx/` and `src/` because those names did not clarify the contents.
Workflow APIs retain their dependency boundaries; CLI argument parsing remains
confined to the executable. The shared package installs the MIT notice once.

Use `alloc`, `lex`, `elab`, `format`, `lint`, and `prove` consistently in paths,
modules, library names, specifications, and tests. Rename `surface` to `lossless`
to describe its retained source information. These syntax views preserve token
ownership and connect to semantic checking; the naming change does not introduce
another tree or conversion pass.

Historical decision logs and raw benchmark artifacts retain their original names
and measurements. Current documentation, build recipes, and test discovery use
the new paths. This change makes no performance claim.
