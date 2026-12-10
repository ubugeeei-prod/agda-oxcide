# 0193: Reuse checked imports, not parsed ones

Status: the measurement is done; the design below is being implemented in the
two steps it names.

Record 0191 puts repeated import checking first and asks what reusing parsed
dependencies saves. Record 0093 proposed sharing checked imports and listed
what stands in the way.

The [first-import trial](0213_checked_import_sharing_trial.md) measures
worker-local and cross-worker sharing on a restricted checkpoint.

## Reusing parsed trees is not the lever

Keeping the tree of every import for each worker made a serial batch of eight
roots 6.1% faster and a single root 4.1% slower, because the trees that are
kept are marked by the major collector. See the
[measurements](../bench/history/2026_12_11_parsed_import_reuse/README.md). The
experiment was not merged. The other 94% of what a repeated import costs is
its elaboration and type checking.

`Parallel.map_with` was added for that experiment and stays: it gives each
worker a state that no other domain touches, which is where anything a worker
reuses between files has to live.

## What a checked module may depend on

A checked module can be used again only if checking it again would give the
same result. Today that does not always hold: the builtins that `BUILTIN`
pragmas bind and the instances that are registered are tables of the session.
A module sees what every module loaded before it has bound, also modules it
does not import.

Upstream Agda 2.8.0 has the same tables. With `Lit` containing only
`three = 3`, and no interface files:

| Checked | Upstream | agx |
| --- | --- | --- |
| `Lit` alone | no binding for builtin ZERO | natural literals need NATURAL |
| A root that imports `Agda.Builtin.Nat`, then `Lit` | accepted | accepted |
| A root that imports `Lit`, then `Agda.Builtin.Nat` | no binding for ZERO | rejected |

Upstream then writes an interface for `Lit`, and with interfaces enabled
accepts `Lit` alone afterwards. So the result of checking a module can depend
on what was loaded before it, in both implementations. An earlier version of
this record said that upstream checks each module against its own imports
only. That was wrong, and a design that made modules see only their imports
would have rejected programs that upstream accepts.

That dependence is also why one session cannot simply be kept across the
files of a request, which is option 1 of record 0093: the second file would
see the builtins of the first.

## Decision

Acceptance does not change. Reuse is added only where it cannot change it.

1. **Record what each module depended on.** While a module is checked, keep
   beside the session's tables the builtins and instances that the module's
   own imports bring, in the order they were bound. A lookup that the
   session answers differently from that view means the module saw something
   that its imports did not bring. Such a module, and every module that
   imports it, is marked as not reusable. For every other module the result
   is a function of its bytes and of the checked modules it imports. Instance
   candidates are taken from the view: a candidate has to be in scope, so the
   module that declares it is among the imports, and the count of candidates
   no longer depends on what else was loaded. This step changes no result.
2. **A worker keeps the reusable modules it has checked.** A module is kept
   by path together with its bytes, the modules it imported, and what its own
   check cost. A later file of the same worker uses it when the bytes at that
   path are the same and each of its imports, resolved through the loader of
   the file now being checked, is again the module it was checked against.
   The session's tables start empty for each file and receive what a kept
   module bound when it is used, as if it had been checked. The loader still
   reads every import, so the byte budget is charged as before and a changed
   file is never answered with an old result. The step budget is charged what
   the module cost when it was checked.

A kept module is always the result of a check that succeeded. Any failure of
a file that used kept modules, including resource exhaustion, discards
everything the worker kept and checks that file again from nothing, so every
diagnostic comes from a check that shared nothing.

## Open questions

- A builtin bound twice to different names is silently bound to the later one.
  Upstream refuses the second binding.
- Kept modules grow the worker's store until its bound on definitions is
  reached, which discards them. Whether the language server needs eviction
  that is finer than that.
- The step budget of a file that uses kept modules counts the recorded cost
  of each. Values that the kernel caches when they are first forced may make
  that differ from the cost of checking alone, in either direction. It will be
  measured on the standard library.
