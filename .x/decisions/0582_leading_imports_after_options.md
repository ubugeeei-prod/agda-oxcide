# Share leading imports after OPTIONS pragmas

Batches of `agx check` reuse a checked leading import
([decision 0216](0216_parallel_checked_imports.md) for parallel workers,
[decision 0337](0337_share_serial_import_state.md) for a serial batch). Until
now the leading import had to be the first declaration of a module with an
empty preamble and no parameters. Almost every standard-library module starts
with `{-# OPTIONS --cubical-compatible --safe #-}`, and parameterized modules
write their imports before the header. Neither registry saw a leading import
in any of the 62 roots of the
[parallel scaling batch](../bench/history/2026_12_12_parallel_scaling/README.md).

The leading import is now the first declaration after the OPTIONS pragmas
that begin the file:

- an import written before the header, whatever parameters the module has,
  because the parameters are bound after the preamble; or
- with only OPTIONS pragmas before the header, the first declaration of a
  module without parameters, as before.

Any other pragma or declaration before it keeps the fresh check.

An OPTIONS pragma sets only the root's own options. An imported module is
checked from the session defaults, its library's flags, and its own pragmas,
never from the importer's. Checking the pragmas changes only the root's
state and the kernel's `level_universe` mode, which `check_module` saves and
restores around every import and each root sets from its own options before
its first declaration. The checkpoint at the end of the import therefore
holds the same session for every root. The root's options meet the import where it is imported:
`Options.incompatible_import` runs in `load_module`'s `import`, which a
restored session also reaches through its `Checked` entry. A restored root
that fails is checked again from scratch, as before, so a rejected option
reports the fresh diagnostic.

The parallel registry kept the first eight names it saw. In path order the
batch filled them with one-time imports such as `Data.Empty`, and nine roots
that start with `Relation.Binary.Bundles` bypassed the registry. At capacity a
new name now replaces the oldest entry whose only check finished without a
second demand, as the serial cache already does. Pending and published
entries stay, and the registry still holds at most eight names.

## Open question

A Marshal image loses the physical sharing between restored values and the
kernel's preallocated constants, so a restored check can take a few more
kernel steps than a fresh one. A unit test showed one extra step for a root
that uses an imported definition. Outcomes differ only at the exact step
budget. Structural sharing across domains would remove the difference, but
needs a snapshot whose type the compiler accepts as shareable.

## Evidence

Unit tests in `check_test.ml` compare each cached check with a fresh one:
roots after an OPTIONS pragma, a root whose `--safe` the import violates, an
import before a parameterized header, and preambles that keep the fresh
check. Another test fills the parallel registry with one-time names. The
[measurement](../bench/history/2026_12_12_leading_imports_after_options/README.md)
gave identical output at every job count, a 3.5% shorter serial batch, and no
change in parallel wall time.
