# Delivery and acceptance

## Phase 1: compatibility

1. Establish pinned developer tools, deterministic test discovery, a source and
   syntax foundation, and colocated safe Agda proofs.
2. Vendor pinned forks/snapshots under `.x/fixtures/git/`; keep project-authored
   positive and negative cases under `.x/fixtures/owned/`. Preserve licenses,
   provenance, upstream revisions, entrypoints, options, and dependency versions.
3. Implement Agda syntax and layout, imports, dependent elaboration, conversion,
   unification, universe solving, coverage, positivity, termination, records,
   modules, instances, rewriting, reflection, and the cubical features required by
   the selected corpus. Unsupported features are diagnostics, never silent passes.
4. Implement formatting and native lowering using shared infrastructure. Test
   formatting for idempotence, comments, layout, and preservation of meaning.
5. Complete `agx check`, `build`, `run`, `fmt`, `test`, `bench`, and project/package
   workflows; provide standalone platform releases and installation integrity checks.
6. Pass the full pinned corpus with matching upstream outcomes, run executable
   behavior comparisons, and measure cold/warm/edit performance and memory.

An upstream-Agda pass establishes the oracle baseline only. Tokenization,
formatting, or parsing a package does not mean agx supports that package. Each
stage records its own result; missing stages fail the completion gate.

### Performance TODOs

- [x] Collect the initial CLI, checking-stage, same-revision, and single-edit
  benchmarks on owned inputs. See [performance measurements](../.x/bench/README.md).
- [x] Compare agx with upstream Agda on the colocated specifications, with the
  same outcome on every file. See the
  [comparison](../.x/bench/history/2026_12_10_self_check/README.md); the inputs
  are small and it is not a package benchmark.
- [ ] Add selected pinned Agda packages after agx can check them. Record
  equivalent upstream outcomes separately. Measure cold and warm project runs,
  retained workspace memory, and recomputation across document dependencies.
- [ ] Design performance targets after measuring the baseline. Set budgets for
  cold checking, tail latency after edits, and memory on each reference
  platform. Identify the hot functions that need compile-time `[@zero_alloc]`
  contracts. Set regression tolerances using measured run-to-run variation.

## Phase 2: specification self-hosting

Check every colocated Agda specification with agx. Retain independent upstream
checking, negative soundness cases, and implementation correspondence evidence.
Do not bootstrap by allowing unresolved goals or trusting saved interfaces.

- [x] `./x check` runs agx over every colocated specification and the owned
  fixtures, in addition to upstream Agda. The negative fixture must be rejected
  for the reason the oracle reports.
- [ ] Negative soundness cases exist for typing, coverage, termination,
  positivity, universes, and `--without-K` reflexive equations; extend them
  with the upstream failing-test corpus.
- [ ] No correspondence evidence yet links a specification to its
  implementation beyond the executable cases beside each one.

## Phase 3: measured optimization

Optimize the established workloads with allocation control, compact arenas,
sharing, lazy conversion, incremental queries, SWAR/SIMD, parallel scheduling,
and I/O improvements. Preserve soundness, compatibility, deterministic diagnostics,
and public runtime behavior. Every optimization needs a reproducer, a relevant
proof/equivalence argument, and raw before/after measurements.

Performance-sensitive data structures and ownership are designed in Phase 1;
Phase 3 is not permission to defer them.
