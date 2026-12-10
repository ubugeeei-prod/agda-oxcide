# 0087: A constructor takes its parameters as hidden arguments

## Decision

In an expression the parameters of a constructor's datatype are the first
hidden arguments of the constructor, before the hidden arguments it declares
itself. One that is written, by position or by name, is checked against the
parameter's type and must agree with the expected type when that is known.
The others come from the expected type, or are metavariables. Constructor
terms still do not store parameters.

## Rationale

`mk {lzero} {lzero} {ℕ} {Bool} 1 true` is accepted upstream and was rejected
here: hidden arguments were applied to the constructor's type with the
parameters already removed. That also read the first hidden argument of
`_∷_ {0} 1 []` as the length, which upstream rejects, because there it is the
element type.

## Evidence

A named case in `heads_test` gives parameters by position and by name, gives
only a constructor's own hidden argument by name, infers a constructor
application with a parameter written, and rejects a positional length and a
parameter that disagrees with the expected type. Upstream Agda 2.8.0 agrees
on each source.

## Open questions

- In a pattern the parameters cannot be written. Upstream allows them by
  name there.
