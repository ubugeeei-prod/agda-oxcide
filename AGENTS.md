# Working agreements

- Write source, documentation, diagnostics, tests, and commit messages in English.
- Work directly on `main` with small commits and frequent pushes until the
  project owner changes this policy. Existing contributor pull requests can be
  reviewed and merged without changing that delivery policy.
- For parallel work, give each lane a bounded file scope and an observable
  verification target. Use short-lived worktrees from current `main` when
  builds or commits would interfere. Bring each verified increment back to
  `main` as soon as it is ready and check the combined head.
- Make small commits using Conventional Commits. Never prefix titles with `[codex]`.
- Record decisions, rationale, evidence, and open questions in `.x/decisions/`.
- Use lowercase `snake_case` for authored filenames, except standard names such
  as `README.md`, `AGENTS.md`, and tool-required names. Align module basenames:
  `source.ml`, `source.mli`, `source.agda`, and `source_test.ml`.
- Name components by their concrete responsibility, such as
  `agda-oxcide/semantics/typing`.
- Keep Agda specifications and proofs beside the implementation they describe.
  Do not create a root-level proof directory.
- Keep language-independent libraries under `lib/`; group text primitives in
  `lib/text/`. Put the Agda-specific implementation in `agda-oxcide/`, including
  its `bin/` entrypoint and shared syntax, semantics, and tooling libraries.
  Generic libraries must not depend on the processor; production libraries must
  not depend on development code. `.x/` owns native development tasks, verification,
  benchmarks, decision records, and shared fixtures. Use short component names:
  `lex`, `alloc`, `intern`, `build`, `elab`, `fmt`, `lint`, and `prove`.
  Colocate documentation, unit tests, and allocation tests with implementations.
  Preserve external fixture filenames and licenses under `.x/fixtures/`.
- Express tests as named behavioral cases with clear expected and actual values.
  Prefer small functions over long monolithic test blocks. Preserve exhaustive
  boundary coverage when improving readability.
- Treat performance as a design constraint. Measure before claiming an improvement.
- Own performance-critical data structures and algorithms in this repository.
  Bound externally driven work, retained memory, collision chains, recursion,
  queues, and output. Treat resource exhaustion and cancellation as distinct from
  semantic errors; never cache an incomplete check as successful.
- Keep production OxCaml code free of third-party OCaml/opam dependencies. The
  bundled standard library and runtime are allowed. Tests may use the pinned
  test-only packages that `.x/decisions/0107_test_only_dependencies.md`
  admits; production libraries must never depend on them. Keep the Rust Cranelift bridge and
  developer-only executables distinct from the production runtime dependency graph.
- Keep development task logic and tests in OxCaml. Do not introduce a task-runner
  dependency or shell/Python task logic. The tracked `x` and owner-requested
  `x.ps1` are thin platform bootstrap entrypoints; keep task logic in OxCaml.
  Nix and CI invoke native commands.
- Preserve all source bytes, including trivia and malformed input, in syntax storage.
- Never accept unsupported syntax, unchecked declarations, or unresolved goals as success.
- Distinguish specification proofs, executable conformance tests, and end-to-end
  implementation refinement. Do not describe one as another.
- Run the checks relevant to each change. If a PR is created, verify its CI result.
- Prefix shell commands with `rtk`; use `rtk proxy` for unsupported commands.

See `/Users/nishimura/.codex/RTK.md` for the local shell convention.
