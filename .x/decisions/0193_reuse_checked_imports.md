# 0193: Reuse checked imports, not parsed ones

Status: the measurement is done; the design below is being implemented in the
two steps it names.

Record 0191 puts repeated import checking first and asks what reusing parsed
dependencies saves. Record 0093 proposed sharing checked imports and listed
what stands in the way.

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
same result. Today that does not hold, for one reason: the builtins that
`BUILTIN` pragmas bind and the instances that are registered are tables of the
session. A module sees what every module loaded before it has bound, also
modules it does not import. So a module that writes `3` without importing the
naturals is accepted when the root happened to import them first, and
rejected when it is checked alone. Upstream checks every module against the
interfaces of its own imports and rejects it in both cases.

The same leak makes one session unsafe to keep across the files of a request,
which is option 1 of record 0093: the second file would see the builtins of
the first.

## Decision

1. **A module sees only what its imports bring.** Each module is checked with
   its own view of builtins and instances, empty at the start. Importing a
   module adds what that module and its imports bound, in the order they bound
   it. The kernel's bindings for natural and boolean literals follow the view.
   A checked module is then a function of its bytes and of the checked modules
   it imports, as upstream has it. This step changes which programs are
   accepted, only towards upstream, and is useful without the second.
2. **A worker keeps the modules it has checked.** A module is kept by path
   together with its bytes, the modules it imported, and what its own check
   cost. A later file of the same worker uses it when the bytes at that path
   are the same and each of its imports, resolved through the loader of the
   file now being checked, is again the module it was checked against. The
   loader still reads every import, so the byte budget is charged as before
   and a changed file is never answered with an old result. The step budget
   is charged what the module cost when it was checked.

A kept module is always the result of a check that succeeded. Any failure of
a file that used kept modules, including resource exhaustion, discards
everything the worker kept and checks that file again from nothing, so every
diagnostic comes from a check that shared nothing.

## Open questions

- A builtin bound twice to different names is silently bound to the later one.
  Upstream refuses the second binding. Step 1 keeps the present behavior.
- Kept modules grow the worker's store until its bound on definitions is
  reached, which discards them. Whether the language server needs eviction
  that is finer than that.
- The step budget of a file that uses kept modules counts the recorded cost
  of each. Values that the kernel caches when they are first forced may make
  that differ from the cost of checking alone, in either direction. It will be
  measured on the standard library.
