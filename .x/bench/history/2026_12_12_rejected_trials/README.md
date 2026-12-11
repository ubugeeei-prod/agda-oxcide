# Rejected trials of the fourth performance round

Each trial was measured as in the
[option default comparison](../2026_12_12_option_defaults/README.md), using
cachegrind instruction counts of release builds on a dedicated testbox. Every
trial gave the same output on every workload. None was kept.

| Trial | Base | nat | list | boolean | three |
| --- | --- | ---: | ---: | ---: | ---: |
| Arguments of a stuck function call collected from its spine directly | `5b399d9` | +0.11% | +0.08% | −0.06% | +0.04% |
| Spines of postulate and datatype applications built without a temporary argument list | `6abc20b` | +2.84% | +2.59% | +3.49% | +2.53% |
| Module parameter counts in the dense id array | `810b2bf` | +0.16% | +0.18% | +0.08% | +0.30% |

- `Eval.apply` on a stuck function value built `EApp argument :: spine` and
  reversed it with `List.rev_map`. A direct loop that prepends the arguments
  saves two words for each call, which is within noise.
- `eval_application` boxes the operands of an application in a list before it
  reaches the head. The list is garbage when the head is a postulate or a
  datatype. A Memprof profile of `Data/Nat/Properties` attributed 14.7% of
  sampled words to that list. Walking to the head first and building the
  retained spine directly cut minor words by 1.2%. The walk and the extra
  global lookup on every application, including those of functions, cost
  more than the saved allocation.
- `module_parameters`, from `1e8754d`, holds only definitions of
  parameterized modules. An array that grows to the largest declared id
  spends more in `pool_sweep` and array creation than the hash table does.

The lexer's token buffer starts at 64 slots and doubles, so the copies
account for 11% of words allocated or promoted into the major heap on
`Data/Nat/Properties`. Standard-library sources average 0.32 tokens per byte,
with a maximum of 0.60. Sizing the first buffer from the source length would
remove most copies, but it breaks the lexer's tested contract that a long
single token allocates at most 4 KiB. That trial was not built.

[Instruction samples](instructions.csv)
