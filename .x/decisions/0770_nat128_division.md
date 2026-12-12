# Division by a positive unsigned integer

`div_mod` in `lib/nat128/nat128.ml` consumes 16 big-endian bytes,
starting with each byte's highest bit. It shifts the partial remainder,
adds the next input bit and conditionally subtracts the divisor once.
The implementation ignores the carry from this shift. A bound on the
reduced remainder alone would still allow the shift to overflow.

Model the input as a sequence of bits in that order in
`lib/nat128/nat128.agda`. Use the capacity of the prefix already read,
starting at one and doubling for each bit. This handles any width,
including 128 bits, without enumerating inputs.

* `Division.step-valid` preserves the quotient and remainder equation,
  the strict remainder bound and the bound on the quotient. The shifted
  remainder is below twice the divisor, which justifies one subtraction.
* `Division.correct` applies these invariants to any successful result.
  Zero divisors return no result by definition, and `Division.only-zero`
  proves the converse.
* `Division.no-lost-carry` shows that the shifted remainder fits even
  before subtraction. The old remainder is bounded by the old prefix
  because the quotient times the divisor is nonnegative. Appending
  the next bit therefore fits within the new prefix capacity.

Agda 2.8.0 with `--double-check --ignore-interfaces` and agx check
these proofs and the example of 13 divided by 3. The specification uses
natural numbers for intermediate arithmetic. Correspondence with byte
extraction, mutable buffers and the concrete carry and borrow loops
remains open.
