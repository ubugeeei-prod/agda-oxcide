# 0070: Module tests state a source and its outcome

## Decision

`.x/source_cases` (`agx-source-cases`) is the helper for elaborator module
tests. A case is an Agda source that either checks or is rejected, and a
rejection names a fragment that the message must contain. A rejection for
another reason fails the case. Sources run through `Check.run`, the same
pipeline as the command line.

Modules with a value-level interface (`context`, and the kernel checker
through goal candidates) are also tested directly on values.

## Rationale

Most elaborator modules have no useful interface below "elaborate this
source": their inputs are syntax trees plus a state that only earlier stages
can build. Constructing those by hand would test the construction. A source
case tests the behaviour a user sees, and stays valid when modules are
reorganized.

Asserting the reason matters. A case that only asserts failure passes when the
source is rejected for something unrelated, for example an unsupported
construct earlier in the file, and then protects nothing.

## Evidence

The helper has four named cases of its own, including that `rejects` fails for
an accepted source and for a different message. Writing the module cases this
way found ten differences from upstream Agda 2.8.0, recorded in 0071.

## Open questions

- Expected outcomes were compared with upstream by hand while writing the
  cases. They are not re-run against upstream by `./x oracle`.
