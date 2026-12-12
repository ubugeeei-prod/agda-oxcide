# Account for the byte pass in unsigned division

[0770](0770_nat128_division.md) bounds the shifted remainder as a
natural number. To justify ignoring the final carry in the byte loop,
model `multiply_add remainder 2 bit` on a big-endian buffer indexed by
its length. A digit carries evidence that it is smaller than the base.
The final digit is processed first so recursion follows the carry.

In [the specification](../../lib/nat128/nat128.agda), `Limbs.run`
returns a buffer of the original length, a Boolean carry and a proof
of conservation. At width `n` the output represents the exact value
after adding back the carry times `base^n`. The decoded output is
strictly below that weight. Consequently the carry agrees with the
overflow check, and the prefix bound from 0770 excludes overflow for
the division pass.

`Bytes` specializes to base 256 and defines the 16-byte word pass.
Agda 2.8.0 with `--double-check --ignore-interfaces` and agx verify
the symbolic proofs, a carry across two bytes and overflow at one
byte. Direct normalization of the two-byte carry and overflow probes
exhausted agx's checking budget. The checked examples use
`checked-pass` and exercise overflow at the one-byte threshold.

The proof uses an arithmetic split at the base. Relating that split to
the machine bit mask and right shift, verifying mutation of the byte
buffer and proving the in-place subtraction loop remain open.
