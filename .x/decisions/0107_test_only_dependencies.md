# Test-only dependencies: property tests and mutation testing

Status: adopted by a maintainer without a pull request; the owner may revisit it.

## Decision

Production OxCaml code keeps the rule of no third-party OCaml/opam
dependencies. Tests may use a short list of pinned packages. The first one is
`qcheck-core.0.91`. It provides property tests with integrated shrinking, so a
failure is reported as a small counterexample instead of a seed. `./x setup`
installs it. The dependency check (`.x/verify`) accepts a package from that
list only inside a dune `tests` stanza. A library, executable, or other stanza
that uses it fails the check as before.

Mutation testing with `mutaml` is evaluated here, not adopted. It works on this
code base, but only with local patches (see below), so it stays an on-demand
tool and is not part of `./x setup` or CI.

## Rationale

Randomized tests already exist in `utf8`, `scan`, `json`, `lex`, and
`size_change`. They compare an implementation against a reference over fixed
seeds. When one of them fails, it reports the first failing input. Shrinking that
input to a minimal case by hand is the expensive part. Writing a shrinking
generator library in this repository would cost more than these tests are worth.

The production rule exists to keep the runtime dependency graph auditable and
owned. A test-only package never reaches `agx` or the installed libraries, and
the dependency check enforces that boundary by stanza kind.

## Evidence

`lib/size_change` was the pilot. All numbers were measured on Apple Silicon with
the local switch.

- Property: `check` agrees with the closure by its definition, a naive fixpoint
  over every adjacent pair. The property runs 2,000 generated graphs of up to
  seven calls between four functions with 2×2 matrices. It runs in well under
  a second as part of `size_change_test`.
- Mutation testing at a rate of 100% produced 113 mutants in `size_change.ml`.
  The tests killed 81, 2 timed out, and 30 survived. Of the 30 survivors:
  - 27 cannot change behavior. These are hash constants and table sizes; the
    component restriction and its fast path, which only drop edges that cannot
    form a cycle; the `decreases` loop bound, because `get` returns `Unknown`
    outside the matrix; and the cell code of `Lt`, which only orders codes.
  - 2 remove one side of the closure: the `incoming` table and the loop over
    it in `check`. The property test also holds for these mutants. Every path
    composite is a derived edge extended on the right by an original call, so
    the outgoing side alone completes the closure. This is inferred, not proven.
    If it holds, dropping the `incoming` table is a possible simplification.
    It is recorded here and not done here.
  - 1 is a real gap: `max_edges < 0` mutated to `< 1`. A case for a limit of
    zero now kills it.

## Running mutation testing locally

The released `mutaml.0.4` and its dependency `ppx_deriving_yojson.3.10.0` do not
build against OxCaml's `ppxlib.0.39.0+ox`. The changes needed are small and
mechanical:

- `ppx_deriving_yojson`: `Ptyp_var`, `Ptyp_alias`, and `Ptyp_poly` take jkind
  annotations; `Ptyp_tuple` elements carry labels; `Pcstr_tuple` holds
  `constructor_argument` records.
- `mutaml`: `Ppat_tuple`, `Ppat_array`, and `Ppat_constraint` change their
  arity, and the unboxed pattern constructors need cases.
- `mutaml` writes its `.muts` files beside the source under `_build`, where dune
  removes them. An output directory such as `MUTAML_OUTPUT_DIR` is needed.

With those pins, a library opts in with `(instrumentation (backend mutaml))`.
Then `dune build --instrument-with mutaml` builds the instrumented test, and
`mutaml-runner` and `mutaml-report` run it and report the results. The 113
mutants of `size_change` took under a minute.

## Open questions

- Upstream the OxCaml patches to `mutaml` and `ppx_deriving_yojson`, or keep
  them as pins in this repository? Superseded by 0108: the repository owns its
  mutation testing and needs neither.
- Which other modules get properties first? Candidates with a clear reference
  are `Mixfix` resolution against a brute-force parser and `Unify.invert`
  against its definition.
- Should the existing fixed-seed randomized tests move to QCheck? They pass
  today, so moving them is only worth it when one of them next fails.
