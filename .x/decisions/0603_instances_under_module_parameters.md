# Instances under module parameters

Instance declarations in a parameterized module, including an anonymous
`module _ {A : Set} where`, were refused as unsupported, and so was applying
a record module whose field is declared `field instance`. Copies made by
`module N = M 3` and `open M 4` were never candidates. This record covers
the third instance round.

## Decision

An instance declared under module parameters is indexed by the class its
type ends in under those parameters, as Agda's `addTypedInstance` reads
the type with the parameters in the context. Search applies a global
candidate to as many variables of the context as its scope entry takes:
within the declaring module these are the module's parameters, as
`freeVarsToApply` gives them, and outside it the candidate's type still
binds them. An explicit parameter therefore makes the candidate unusable
outside its module (`InstanceNoCandidate`, as pinned Agda reports), and a
hidden one becomes a metavariable that the comparison may solve or leave
unsolved. An anonymous instance is still a candidate only in its own module
and takes the parameters recorded when it was registered.

Module application follows `applySection`, which makes the copy of an
instance an instance (`addNamedInstance` in `copyDef`). The copy of a
projection of a `field instance` is one too, so `where open Q q` and
`open Q {{...}}` bring the field into search. The copy is indexed under the
application's context; a copy that still takes an explicit argument, as
from applying a two-parameter module to one argument, is not registered,
and no warning is reported for it. Two applications of the same module
give two candidates and the goal is ambiguous, as in pinned Agda.

Instance declarations in a `where` module of a clause stay unsupported.

## Awake equations

A candidate's comparison retried every postponed equation and discarded
the candidate if any of them failed. Agda's `checkCandidateForMeta` wakes
only the constraints blocked on metavariables the comparison solved. In
`Data.Rational.Unnormalised.Properties`, an unrelated postponed equation
about `_/_` applications failed when retried inside the trial, while
outside it the equation succeeds once the goal of `*≡*` is known, so the
omitted `.{{_ : NonZero (p ℕ.* r)}}` pattern variable was discarded and the
module stopped with `No instance of type NonZero (p * r)`. A search now
records which metavariables each postponed equation waits on, and a
candidate wakes only those whose metavariables its comparison solved.
`Data.Rational.Unnormalised` and its `Properties` check.

## Evidence

- Feature cases `ch38/ex21_parameterized_instances` (accept) and
  `ch38/ex22_copied_instances_ambiguous` (reject with
  `UnsolvedConstraints`) agree with `./x oracle`.
- Pinned Agda 2.8.0 agreed with agx on probes for instances applied to
  their module's parameters, explicit and hidden parameters outside the
  module, `module N = M 3`, `open M 4`, both together, renaming and
  `using ()`, a postulated instance in a parameterized module, an imported
  parameterized module, `open Q {{...}}` and `module R = Q q` for a
  `field instance`, a private instance in a parameterized module, and an
  `OVERLAPPABLE` instance copied by `open M 4`.
