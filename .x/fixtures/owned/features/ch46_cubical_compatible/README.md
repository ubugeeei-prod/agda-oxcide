# Cubical compatible

Cases for the Agda user manual page `language/cubical-compatible`: which
modules Cubical Agda may import, and the coinfective `--cubical-compatible`
option. ex01, ex03, and ex05 are libraries that later cases import.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_compatible_library` | accept | A `--cubical-compatible` module |
| `ex02_used_from_cubical` | accept | A `--cubical` module imports and matches on it |
| `ex03_without_k_library` | accept | A module with only `--without-K` |
| `ex04_without_k_into_cubical` | reject | `--cubical` cannot import a `--without-K` module |
| `ex05_default_library` | accept | A module with the default options, including K |
| `ex06_default_into_cubical` | reject | `--cubical` cannot import it either |
| `ex07_compatible_refutes_k` | reject | `--cubical-compatible` implies `--without-K` |
| `ex08_without_k_imports_compatible` | accept | A module without the option may import one with it |
| `ex09_compatible_imports_without_k` | reject | A `--cubical-compatible` importer needs compatible imports |

## agx status

Checked at the commit that added this chapter. agx accepts all 5 libraries
and importers that Agda accepts, except ex02, which stops at "unsupported:
option --cubical". Of the 4 reject cases, agx rejects ex07 for the
expected reason, refuses ex04 and ex06 as unsupported `--cubical`, and
accepts ex09.

Parity bug: agx accepts ex09, which ignores the coinfective import check.
