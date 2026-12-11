# Guarded type theory

Cases for the Agda user manual page `language/guarded`: the later
modality, `@tick`/`@lock` binders, and the restriction on tick
application. ex08–ex10 combine `--guarded` with `--cubical`.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_later_modality` | accept | `primLockUniv`, a tick type, and an applicative `▹` |
| `ex02_lock_synonym` | accept | `@lock` as a synonym for `@tick`, and dependent later `▸` |
| `ex03_tick_needs_guarded` | reject | Tick binders need `--guarded` |
| `ex04_guarded_stream` | accept | A guarded recursive stream through a delayed fixed point |
| `ex05_tick_used_twice` | reject | A tick cannot be used twice |
| `ex06_bound_after_tick` | reject | A variable bound after a tick cannot be applied to it |
| `ex07_tick_on_both_sides` | reject | A tick cannot occur in both the function and its argument |
| `ex08_later_extensionality` | accept | Paths commute with later under `--cubical` |
| `ex09_interval_after_tick` | accept | Interval variables are exempt from the tick rule |
| `ex10_ordinary_after_tick` | reject | The exemption does not cover ordinary variables |

## agx status

Checked at the commit that added this chapter. agx refuses all 10 cases.
Cases that write a `@tick` or `@lock` binder stop at "unsupported syntax:
expected @0 or @erased". The others stop at "unsupported: option
--guarded" or "unsupported: option --cubical". None of the 5 rejected
cases is accepted.
