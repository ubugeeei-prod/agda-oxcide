# Delivery and acceptance

The compatibility target covers all user-facing Agda features. Track the
[language reference](https://agda.readthedocs.io/en/v2.8.0/language/index.html)
and the [tools manual](https://agda.readthedocs.io/en/v2.8.0/tools/index.html),
including features outside the pinned packages, compiler backends and FFI,
interactive operations, library management, and document generation.

Target at least a tenfold speedup over upstream Agda on equivalent large
workloads. Measure cold checking, checking with retained state, and edits
independently across increasing project and dependency-graph sizes. Report
wall time together with CPU, allocation, and peak RSS where available.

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

### Native compilation

- [x] Programmatic Cranelift construction shared by JIT and host object output,
  with verification enabled in release builds. Colocated tests execute native
  calls and branches, link an object independently, and check resource and
  ownership failures. See [the native adapter](native/README.md).
- [x] Exact direct Cranelift pins, a locked transitive dependency graph, retained
  license grants, and automated comparisons with source notices.
- [x] Lower bounded, closed Boolean definitions and single-split selectors from
  checked HIR into one verified, loop-free Cranelift function.
- [x] Run supported Bool and Nat entries through `agx run`, or link them into
  standalone host executables with `agx build -o OUTPUT FILE`.
- [ ] Lower general checked terms and case trees, define runtime representation and
  erasure, and enforce execution budgets before exposing user programs to JIT.
- [ ] Complete `agx build` and `agx run` for general programs, with upstream
  behavior comparisons. Backend tests alone do not establish these.

### Where the standard library fixture stands

The 2026-12-11 run at `b9fc2ca` checked 721 of the 1,187 modules under `src`
of the pinned standard library. Each failure is counted at its first
diagnostic, including those that come from imports. [Raw outcomes](../.x/bench/history/2026_12_11_fixture_compatibility_b9fc2ca/standard_library.json)

| Stops | First failure | Where |
| ---: | --- | --- |
| 46 | missing `Agda.Builtin.Size` | `Size` |
| 41 | missing `Agda.Builtin.Coinduction` | `Codata.Musical.Notation` |
| 36 | termination checking fails for `<₋-accessible[_]` at line 88 | `Relation.Binary.Construct.Add.Infimum.Strict` |
| 27 | two types do not compare equal at line 104 | `Data.List.Relation.Unary.All.Properties` |
| 22 | two level-indexed `Σ` types do not compare equal at line 47 | `Data.Product.Nary.NonDependent` |
| 20 | an implicit argument remains unsolved at line 99 | `Data.Vec.Properties` |
| 18 | a pattern is not recognized at line 610 | `Data.List.Relation.Binary.Sublist.Heterogeneous.Properties` |
| 17 | an operator application does not parse at line 152 | `Data.List.Relation.Binary.Permutation.Setoid.Properties` |
| 15 | an implicit argument remains unsolved at line 586 | `Data.Integer.Properties` |
| 10 | missing `Agda.Builtin.IO` | `IO.Primitive.Core` |

Behind these are sized types, musical coinduction, the builtin modules for
input and output and floating-point numbers, reflection, and whatever each
root module needs after its first failure. Later commits added record
updates, record patterns, more `do` statement forms, and other features
listed below; the next compatibility run will show their effect. These counts
say what to do next. They are not a measure of how much of the language is
implemented.

- [x] Operator sections, notations from `syntax` declarations, instance
  arguments that are passed explicitly, `rewrite` followed by `with`, the
  universe of untyped binders, pattern binders in function types, other names
  for a module, projections of a variable as pattern arguments, and
  generalizable variables in parameter telescopes. See decisions 0076 to
  0082.
- [x] Definitions by the fields of a record result, postfix projections,
  idiom brackets, absurd patterns for records with an empty field, and
  irrelevant fields that eta-equality does not compare. See decisions 0083
  to 0086.
- [x] Constructor parameters as hidden arguments, and sections with a hole
  between two parts left open. See decisions 0087 and 0088.
- [x] The result of an application compared before its arguments,
  metavariables of record type expanded by eta, and a variable given twice
  to a metavariable. See decisions 0090 to 0092.
- [x] Pattern synonyms, and modules of one name looked up together. See
  decisions 0094 and 0095.
- [x] Declarations after the fields of a record, and record fields left to
  be inferred. See decision 0096.
- [x] Modules applied to arguments, names in directives that take their
  module along, and obligations settled after late equations. See decisions
  0097 to 0099.
- [x] Signatures whose level depends on a level they bind. See decision
  0100.
- [x] Metavariables restricted by equations that repeat a variable, and
  levels left open by a generalizable variable's type. See decisions 0101
  and 0102.
- [x] Names that are also parts of operators. See decision 0103.
- [x] Generalizable variables as metavariables: each variable with its own
  nested variables. See decision 0104.
- [x] Patterns and openings in a module's telescope. See decision 0105.
- [x] A function applied to a metavariable compared with the same function
  stuck. See decision 0106.
- [x] Indices that determine a variable bound around the definition. See
  decision 0109.
- [x] Openings, module names, and simple definitions before a record's last
  field. See decision 0096.
- [x] A declaration is refused when its name is already in scope. See
  decision 0110.
- [x] A name that openings bring twice is ambiguous where it is used, and a
  public opening exports a name once. See decision 0111.
- [x] Binary relation inference from a polymorphic operand, and qualified
  access to the members of a selectively opened module alias. See decisions
  0130 and 0131.
- [x] Capture lexical module parameters in generalized types and support the
  two strictness primitives. See decisions 0132 and 0133.
- [x] Character, string, integer, and bounded `Word64` builtins with their
  literals, display, conversions, and literal patterns. See decisions 0258,
  0259, 0261 to 0265, 0289, and 0348.
- [x] Ordinary record updates and record patterns matched by field name. In
  `do` blocks, pattern binds, `where` alternatives, and `let` statements.
  See decisions 0358, 0378, 0382, and 0407.
- [x] Lambda binder forms: hidden arguments bound by name, as-patterns, and
  absurd lambdas after binders. See decisions 0380, 0406, 0408, and 0417.
- [x] Operator sections with several inner holes or outer holes, notations
  declared before their targets, ASCII idiom brackets, and constructor
  operators in patterns. See decisions 0375, 0385, 0394, 0395
  (`sections_with_outer_holes`), and 0399.
- [x] `INLINE` functions seen through in termination checking, projections
  of fields copied by module application, and clauses that split a no-eta
  record only with the `pattern` directive, as Agda requires. See decisions
  0411, 0424 (`project_applied_fields`), and 0437.
- [ ] The rows of the table, in order.

### Read but refused

These forms parse into the lossless tree so that tools see them, and the
checker reports them as unsupported. None is accepted before it has a
meaning.

- Reflection: `quote`, `quoteTerm`, `unquote`, `unquoteDecl`, `unquoteDef`,
  and `macro` blocks. See decision 0420.
- Cubical face constraints such as `(i = i0)`. See decision 0389.
- `abstract` and `opaque` blocks are checked; see decision 0486. Overlapping
  instance fields are checked; see decision 0483 (`instance_search`).
- Floating-point literals, until a `FLOAT` builtin exists. See decision
  0424 (`float_literals`).

### Open soundness fixes

agx accepts some modules that pinned Agda rejects. Each open fix below is
in progress. Until it lands, a module that relies on the missing check can
pass `agx check`.

- [ ] Positivity across a mutual block. Each definition is checked in turn,
  so an occurrence of an already defined member is invisible. Decision 0444
  states the cycle rule the fix must meet.
- [x] The occurs check for index equations. A cycle is reported only for a
  strongly rigid occurrence, so `n = suc (pred n)` stays undecided. Decision
  0442 states the rule and decision 0469 records the fix.
- [x] Variable types after `with` abstraction. A variable whose type
  mentions the abstracted scrutinee takes its abstracted type. Decision 0454
  states which variables must be retyped and decision 0477 records the fix.
- [ ] Metavariable solutions outside the pattern fragment. Decision 0446
  proves why a spine of distinct variables is the boundary.
- [x] Validation of every `BUILTIN` binding against the shape Agda expects.
  Decision 0457 records the fix, and decision 0460 proves on a model that
  the datatype shapes do not depend on the order of the constructors.
- [ ] `--safe` across imports. A `--safe` module may import a module without
  `--safe`. Decision 0461 proves that Agda's check of direct imports is
  enough.
- [ ] Large indices without K. An index type larger than the data sort is
  accepted. Decision 0465 proves the level order such a check would use
  sound.

Decisions 0442, 0444, 0446, 0454, 0458, 0460, 0461, and 0465 are
specification proofs about models. They are not proofs about the OxCaml
implementation and do not close these items. The fixes are checked by
their executable cases and owned fixtures.

### Performance TODOs

- [x] Collect the initial CLI, checking-stage, same-revision, and single-edit
  benchmarks on owned inputs. See [performance measurements](../.x/bench/README.md).
- [x] Compare agx with upstream Agda on the colocated specifications, with the
  same outcome on every file. See the
  [comparison](../.x/bench/history/2026_12_10_self_check/README.md); the inputs
  are small and it is not a package benchmark.
- [x] Lex by byte class into packed token buffers, and check the files of one
  request on several domains. See the measurements for the
  [lexer](../.x/bench/history/2026_12_10_lexer/README.md) and for
  [parallel checking](../.x/bench/history/2026_12_10_parallel_check/README.md).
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
- [x] Owned negative cases cover typing, coverage, termination, positivity,
  universes, and `--without-K` reflexive equations.
- [x] Run selected upstream failing tests and check their rejection reasons
  with both agx and pinned Agda. See the
  [upstream rejection suite](../.x/fixtures/README.md).
- [ ] Extend the upstream rejection suite to cases with local dependencies
  and additional compiler options.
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
