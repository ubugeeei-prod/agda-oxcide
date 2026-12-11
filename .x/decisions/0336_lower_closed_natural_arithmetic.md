# Lower closed natural arithmetic

Accept checked zero-argument definitions returning builtin `Nat`. Lower
literals, its checked zero and successor constructors, earlier closed aliases,
and saturated addition, truncating subtraction, and multiplication. Use the
checked HIR builtin tags and exact operand and result types to select arithmetic.
Each emitted value carries its SSA operand and exact magnitude in an unboxed
product. Addition and multiplication use the same overflow guards as the kernel.
When subtraction would underflow, both operands still pass the representation
check and the result is zero.

Return `Out_of_range` when any intermediate exceeds `max_int`, including one
that a later operation would discard. Keep unsupported HIR, resource limits,
and backend failures distinct. The zero-argument I64 result and the 256-visit
and 8,192-word limits match the shape of the Boolean lowering boundary. The
compiler emits arithmetic through the in-memory builder and verifies it before
JIT execution, object emission, or a human-readable CLIF dump.

The colocated safe Agda model carries evidence for every admitted intermediate
and proves that decoding an admitted result gives the Agda natural value. Native
tests cover a positive polynomial, zero, truncating subtraction, exact-bound
objects, refusal of overflowing addition, multiplication and successor, and
the transition from visit 256 to 257. The JIT and independently linked object
tests exercise the encoder and backend. The Boolean implementation and CLIF
baselines are unchanged.

## Performance

Apple M5 Pro, pinned OxCaml 5.4.0+ox, release `-O3`. The harness prechecked
the source, verified equal CLIF and JIT results on the unary controls, and
checked JIT results on the natural workloads. The measurements below cover
only lowering. Unary controls compared an `acc4fcb` copy with the current
library in the same process in nine alternating 100,000-operation pairs.
Natural workloads used nine batches of 100,000 operations for the polynomial
and 10,000 for a 63-addition chain. The chain uses 253 of the 256 visits.

| Entry | Previous CPU ns | Current CPU ns | Previous heap bytes | Current heap bytes |
| --- | ---: | ---: | ---: | ---: |
| `two-flips` | 575.3 | 561.1 | 2312 | 2312 |
| `nested-true` | 793.6 | 794.7 | 3224 | 3224 |
| `polynomial` | — | 254.2 | — | 1304 |
| `steps.t63` | — | 4237.9 | — | 17144 |

Each value is the median across batches. The unary controls use identical
source and allocation sizes, with overlapping timing ranges. Raw CPU samples
in nanoseconds per operation follow in measurement order.

```text
two-flips before   626.0 569.9 575.1 566.0 609.1 575.3 564.9 597.5 586.3
two-flips after    573.9 561.1 567.2 543.0 557.4 566.1 560.2 549.7 597.6
nested-true before 806.7 864.4 778.8 820.8 793.6 766.8 782.0 798.9 779.3
nested-true after  821.2 833.9 776.8 794.7 807.4 781.4 798.1 786.7 785.9
polynomial         254.2 260.9 258.7 258.9 257.4 249.6 244.5 247.2 249.9
steps.t63         4292.1 4316.6 4066.4 4184.6 4237.9 4343.0 4207.0 4192.5 4247.8
```
