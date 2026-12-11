# Sized types

Cases for the Agda user manual page `language/sized-types` and the size
builtins in `Agda.Builtin.Size`.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_sized_naturals` | accept | A sized family with `↑_` and a size-preserving `monus` |
| `ex02_size_preserving_recursion` | accept | Division terminates through the size of `monus` |
| `ex03_unsized_division` | reject | The same division fails without sizes |
| `ex04_sizes_need_flag` | reject | Importing the size builtins needs `--sized-types` |
| `ex05_grow_size` | accept | Sizes subtype upward, up to `∞` |
| `ex06_shrink_size` | reject | Sizes never subtype downward |
| `ex07_bounded_size_list` | accept | `Size< i` bounds a list's tail |
| `ex08_size_max` | accept | `_⊔ˢ_` bounds both subtrees |
| `ex09_match_on_size` | reject | Sizes cannot be matched on |
| `ex10_size_lt_irreflexive` | reject | A size is not strictly below itself |
| `ex11_sized_languages` | accept | Coinductive languages with sized derivatives |
| `ex12_sized_membership` | accept | Sized words tested against sized languages |
| `ex13_infinite_size` | accept | Unsized words need a language of size `∞` |
| `ex14_sized_stream_map` | accept | A corecursive call under a size-preserving `map` |
| `ex15_unsized_stream_map` | reject | The same stream fails with guardedness alone |
| `ex16_sized_types_unsafe` | reject | `--safe` refuses `--sized-types` |

## agx status

Checked at the commit that added this chapter. agx refuses 15 of the 16
cases. ex03 is rejected for the expected reason, a termination failure.
ex15 stops at "unsupported: coinductive records". The other refusals
stop at "module not found: Agda.Builtin.Size".

Parity bug: agx accepts ex16 (`--safe --sized-types`), which Agda
rejects.
