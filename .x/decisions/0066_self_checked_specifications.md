# 0066: Check every colocated specification with agx

## Decision

`./x check` runs `agx check` on every colocated `.agda` specification and the
owned fixtures, after upstream Agda has checked the same files. The negative
fixture must be rejected with the reason the oracle reports. `verify self` runs
this step alone.

## Rationale

This is Phase 2 of the roadmap. The specifications are the first real Agda
programs agx must accept, and keeping them in the gate prevents regressions as
the elaborator grows.

Upstream checking stays. An agx pass alone would be circular evidence: a
checker that accepts everything also accepts its own specifications. The
executable negative cases beside the elaborator, and the negative fixture here,
guard against that failure mode; upstream remains the independent oracle.

## Evidence

All 30 specifications discovered by the verifier and four owned fixtures check;
`wrong_type.agda` exits 1 with `Bool !=< Nat`. Checking all tracked `.agda`
files takes about 0.2 s of wall time on the development machine, including one
process start per file. This is a single informal measurement, not a benchmark.

## Open questions

- The step does not compare agx's diagnostics with upstream beyond the one
  negative fixture.
- Specifications import only builtin modules; cross-file imports in the gate
  are exercised by the elaborator and command-line cases instead.
