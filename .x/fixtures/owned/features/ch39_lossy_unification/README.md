# ch39: Lossy unification

Owned conformance cases for the Agda user manual page
[lossy-unification](../../../git/agda/doc/user-manual/language/lossy-unification.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 5 accept cases, agx accepts 1; of 3 reject cases, agx rejects 3.

- `ex01_same_head`: accept; agx rejects (not yet supported). `f 2 = f (1 + 1)` is solved by unifying the arguments instead of first reducing both sides.
- `ex02_constant_function`: accept; agx rejects (not yet supported). For a constant function, `const ?n = const 1` does not determine `?n`, but the heuristic commits to `?n := 1`, so the meta is solved.
- `ex03_constant_function_default`: reject; agx rejects. Without the heuristic, both sides reduce to `P 0` and `?n` stays unsolved.
- `ex04_lossy_commits_early`: reject; agx rejects. Committing to `?n := 1` makes the later constraint `?n ≡ 2` unsatisfiable, a type error that would not happen without the flag.
- `ex05_default_finds_solution`: accept; agx accepts. Without the flag, the same code is accepted: `?n := 2` comes from the second argument.
- `ex06_injective_for_inference`: accept; agx rejects (not yet supported). INJECTIVE_FOR_INFERENCE enables the heuristic for one function only.
- `ex07_bit_vectors`: accept; agx rejects (not yet supported). With the heuristic, the lengths `m` and `n` of `vector` are read off the unreduced index `m + n`, which may surprise a reader.
- `ex08_bit_vectors_default`: reject; agx rejects. Without the flag, `Bit-vector (0 + 1)` reduces to `Bit-vector 1`, and `m + n = 1` does not determine `m` and `n`.
