# OxCaml documentation and performance contracts

Read on 2026-12-10: all 40 substantive Markdown pages in the official
documentation's source directory, `jane/doc/extensions`, at upstream commit
`5bf53c6e462638bc8af9268479ab5b6b47ae556b`. Also inspected the official
documentation index and the search-page scaffold. This covers the complete
extensions manual, including tutorials, references, pitfalls, and examples;
it does not claim to cover every linked external paper or library API.

The project uses OxCaml `5.4.0-ox9`. The current documentation can describe
features newer than this pin. Compile probes against the actual pin before
adopting an API, layout, external primitive, or ownership operation.

## Consequences for implementation

| Area | Contract for agx |
| --- | --- |
| Stack allocation | Mark borrowed scratch arguments `@ local`, local returns explicitly, and allocations that must stay local with `stack_`. Publish the modes in interfaces. A missing interface can force otherwise local argument uses to remain global. |
| Regions | Account for early region closing at tail calls. Delay `exclave_` when intermediate scratch should die before returning. Constant call-stack usage does not imply bounded local-allocation-stack usage. |
| Unboxed types | Pass small products in registers and store numeric arrays flat when measured layouts justify it. `or_null` removes option wrappers for non-null payloads. Mixed-block fields and ABI assumptions must match the compiler pin. |
| Kinds | Preserve concrete layout, externality, and mode-crossing information across interfaces. External numeric stores can avoid GC scanning and write barriers. Abstract `value` defaults may hide these properties. |
| Parallelism | Distinguish portable closures from uncontended state. Publish immutable snapshots, keep solver mutation owned, and partition work before choosing synchronization. More domains can lose to lock serialization, atomics, task overhead, or bandwidth. |
| Capsules | Branding, access, passwords, and unique keys explain ownership transfers. The documented capsule and scheduler APIs are separate libraries, not a reason to add dependencies. Own only the infrastructure that a measured workload requires. |
| Uniqueness | Use explicit ownership for external resources. Do not equate uniqueness with arbitrary destructive update or manual freeing of GC-managed values. Observe mode crossing and the documented pattern-matching/deallocation restrictions. |
| Borrowing | A borrow temporarily permits local aliases; escaping, closure capture, and tail positions matter. Verify support and limitations on the pin before designing an external allocator around it. |
| SIMD | Built-in unboxed vectors avoid boxed-vector copies. The official guide covers amd64 through AVX2. The pinned compiler also lowers specific ARM64 NEON intrinsics, verified for `caml_neon_int64x2_add`. Own the bindings or architecture-specific implementation and preserve exact bounds, tails, and scalar fallbacks. Use the [pin-specific probe and adoption notes](0198_oxcaml_cheat_sheet.md). |
| Comprehensions | A fixed-size single `for ... and ...` array comprehension can allocate its result once; nested clauses may require growth. Evaluation order and overflow checks are part of correctness. This syntax is an option, not a performance guarantee. |
| Templates | `ppx_template` is an external preprocessor, not built-in layout or allocation polymorphism. Use concrete owned implementations under the dependency policy; do not imitate unstable mangled names. |
| Zero allocation | A checked attribute constrains generated code; it does not itself optimize it. Use interface contracts and runtime allocation controls together. Relaxed checks exclude escaping exception paths; strict checks do not. Polls can still be safepoints. No `assume` escape hatch in measured hot paths. |
| Small numbers | Packed arrays differ from ordinary record-field packing. Small integer operations can still require sign extension; smaller values alone do not promise faster code. Check C argument extension rules explicitly. |
| Other extensions | Immutable arrays support publication; labeled unboxed products clarify register results; `let mutable` expresses nonescaping counters; include-functor and module strengthening reduce boilerplate. Probes are useful only with a justified observation strategy. |

## Evidence and proof standard

The [working agreements](../../AGENTS.md#write-oxcaml) apply this reading
inventory before implementation and review. For hot-path work, choose the
workload and performance invariant while designing the change, then check both
on the pinned compiler before integrating it into `main`.

Prioritize time, allocation, retained heap, and algorithmic work over familiar
OCaml style. Make the performance invariant visible in the API and data layout.
Keep an independent correctness oracle and adversarial boundary cases, retain
all benchmark samples, and keep negative results.

Colocation alone does not establish implementation correctness. A standalone
model lemma, a compiler-checked mode, a zero-allocation contract, and an actual
native refinement theorem are different evidence. For semantic hot paths,
extend proofs toward the actual representation and algorithm: scope
preservation, lookup/substitution equivalence, rejection behavior, and cost
bounds. State missing correspondence explicitly. Do not advertise the number
of specifications as a percentage of a completely proven implementation.

## Reading inventory

The links and Git blob identities identify what was read without vendoring
documentation prose or implementation code.

| Page | Git blob |
| --- | --- |
| [_01-tutorials/01-intro-to-parallelism-part-1.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_01-tutorials/01-intro-to-parallelism-part-1.md) | `187d20dc8a0546a70fd02ea0b54f82296626c378` |
| [_01-tutorials/02-intro-to-parallelism-part-2.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_01-tutorials/02-intro-to-parallelism-part-2.md) | `7952d73401f3dea1785bc9633f599be4d59ff1e6` |
| [_02-stack-allocation/intro.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_02-stack-allocation/intro.md) | `16f619e340fdd14592a5fdec36f504332635d4a5` |
| [_02-stack-allocation/pitfalls.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_02-stack-allocation/pitfalls.md) | `7dbadf7912c24c9b45c0294ff10ab61a3ccad7f9` |
| [_02-stack-allocation/reference.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_02-stack-allocation/reference.md) | `b5d10ec3d430bed4143b0de987cda2e48ba7018f` |
| [_03-unboxed-types/01-intro.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_03-unboxed-types/01-intro.md) | `079e8b99416e212ba555ecfd52a0d3d6e23d61e4` |
| [_03-unboxed-types/02-or-null.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_03-unboxed-types/02-or-null.md) | `0c8eb8488ba792608358b3ec524aa97e293e2bcf` |
| [_03-unboxed-types/03-block-indices.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_03-unboxed-types/03-block-indices.md) | `5385f5d888d8f2fdb28e0cd95152ce59441fe973` |
| [_03-unboxed-types/04-c-abi.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_03-unboxed-types/04-c-abi.md) | `95fef132216558786aa0e0e080e9fa29c1b151ba` |
| [_04-parallelism/01-intro.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_04-parallelism/01-intro.md) | `13854f7fcf3feb053e22c33c63e553151b19f804` |
| [_04-parallelism/02-capsules.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_04-parallelism/02-capsules.md) | `65908d9a9d56b65db4c453e482a1d615cbd7fa27` |
| [_05-modes/intro.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_05-modes/intro.md) | `c5e1bb80f84d1c932e8f64539c2ea541b6ddb908` |
| [_05-modes/reference.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_05-modes/reference.md) | `e6d46d71724288b5d468091dde4349458dd6e20a` |
| [_05-modes/syntax.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_05-modes/syntax.md) | `f73d77aec6d7de7d6154846343639c512d1d3435` |
| [_06-kinds/01-intro.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_06-kinds/01-intro.md) | `3315c6b84ee376fc39ab8898667770ed3073ad3a` |
| [_06-kinds/02-syntax.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_06-kinds/02-syntax.md) | `3f902f210fa9fee0895890f780142363f879e6dd` |
| [_06-kinds/03-non-modal.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_06-kinds/03-non-modal.md) | `efc21fc1a62c6446744d9bad4af3a3f388815d68` |
| [_06-kinds/04-types.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_06-kinds/04-types.md) | `2ae6b7234782dc52cacf998ea1b4d9a7a5736f03` |
| [_06-kinds/05-declarations.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_06-kinds/05-declarations.md) | `b30e0085ac7ecc40b24324b515e2e633061b2d78` |
| [_06-kinds/06-implicit.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_06-kinds/06-implicit.md) | `70aa5526a1d37dead44c5254111d8c68445204f1` |
| [_07-uniqueness/01-intro.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_07-uniqueness/01-intro.md) | `d46b40848af246e36b6938cd7bbad7ff28ea1389` |
| [_07-uniqueness/02-reference.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_07-uniqueness/02-reference.md) | `76dbeb728cbe9ea711552e5f3c695904f514846d` |
| [_07-uniqueness/03-pitfalls.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_07-uniqueness/03-pitfalls.md) | `b295506f02aa47d94d9f7eda16e33a1c82007829` |
| [_07-uniqueness/04-borrow.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_07-uniqueness/04-borrow.md) | `15c0578aad50e9b6431a1f92940e23a540ca356f` |
| [_08-comprehensions/01-intro.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_08-comprehensions/01-intro.md) | `b92303e1b2dbc3774774fedeaaf19580a7635e36` |
| [_08-comprehensions/02-details.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_08-comprehensions/02-details.md) | `99522d1e93acf2e2b78d0dddddefc80c2ecc88bd` |
| [_09-simd/intro.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_09-simd/intro.md) | `bb9119cb23edf91573c19d56404b4703dd758fd6` |
| [_10-templates/01-intro.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_10-templates/01-intro.md) | `2849953881dc707349f27a28db7fe84c034fb930` |
| [_10-templates/02-reference.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_10-templates/02-reference.md) | `aa0be5b88f4909812f4e3c03b2e12a376f3f1c95` |
| [_10-templates/03-example.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_10-templates/03-example.md) | `0b8f6292834c74c15c6f169e854b7300620fa1b3` |
| [_11-miscellaneous-extensions/custom-error-messages.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_11-miscellaneous-extensions/custom-error-messages.md) | `359afbd75815f0fb1801a6e0e4de744a695e7501` |
| [_11-miscellaneous-extensions/immutable-arrays.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_11-miscellaneous-extensions/immutable-arrays.md) | `415fafb6b7b5663ed6595ebda92614303153e165` |
| [_11-miscellaneous-extensions/include-functor.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_11-miscellaneous-extensions/include-functor.md) | `c3c879964a6ea5a7b88d7a0a82e9e83fcf2dae77` |
| [_11-miscellaneous-extensions/labeled-tuples.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_11-miscellaneous-extensions/labeled-tuples.md) | `d469b21f3d7b03ccb987261a4549fe24630e63c8` |
| [_11-miscellaneous-extensions/let-mutable.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_11-miscellaneous-extensions/let-mutable.md) | `05ae6c1d7f036b15fe429a2f2ede918915fc75a4` |
| [_11-miscellaneous-extensions/module-strengthening.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_11-miscellaneous-extensions/module-strengthening.md) | `73f6ac26e637feba1ff7ca447473fc50d5a8de4a` |
| [_11-miscellaneous-extensions/polymorphic-parameters.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_11-miscellaneous-extensions/polymorphic-parameters.md) | `20431a6ba7c2a133f2b121a0e77d8700e3ab58d5` |
| [_11-miscellaneous-extensions/probes.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_11-miscellaneous-extensions/probes.md) | `a8ecde42cfb3ec159e2a80b22c43e6152b9d8808` |
| [_11-miscellaneous-extensions/small-numbers.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_11-miscellaneous-extensions/small-numbers.md) | `8d8cfb2a5e6a83e5484e6bc3ef5b5a1d486aa783` |
| [_11-miscellaneous-extensions/zero_alloc_check.md](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_11-miscellaneous-extensions/zero_alloc_check.md) | `8a2ceb3903019c44679d009bf6ad8b1b05e3eac1` |
