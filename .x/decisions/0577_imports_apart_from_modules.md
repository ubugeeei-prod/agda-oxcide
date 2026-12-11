# Imported paths stay apart from the modules they start with

`Category/Instance/Properties/Setoids/Choice.agda:58:11` opens
`Relation R`, the record module of `Categories.Object.InternalRelation`,
in a file that also imports `Relation.Binary`. agx reported "applying a
module whose definitions take different parameters".

## Cause

agx binds `import Relation.Binary` by adding the module at the path
`Relation`, `Binary` of the scope, and the record module `Relation` joins
the same node. Applying `Relation` to `R` then also tried to copy every
definition of `Relation.Binary`, which takes other parameters.

Agda resolves a qualified import through `scopeImports`, a map from the
imported path to the module, apart from the modules in scope. The record
module `Relation` has no submodule `Binary`.

## Change

Each state records the paths of more than one name that files were
imported under. `Session.opened_module`, which `open`, module aliases and
module applications use, leaves out of a module the submodules that only
stand for the next step of such a path. The scope keeps the joined node,
so `Relation.Binary.Setoid` still resolves.

## Evidence

- An `applied_modules` test opens a record module `Ns` applied to a value
  in a file that imports `Ns.Inner` with a parameter, and still uses
  `Ns.Inner.thing`. Pinned Agda 2.8.0 checks it; agx reported the
  unsupported application before.
- `Choice.agda` now checks. The corpus run recorded in
  [record 0576](0576_reexported_applied_submodules.md) covers both
  changes and lost no module of agda-categories, the standard library, or
  the Agda fixture.
