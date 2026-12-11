# Constructors take open modules' parameters from the context

Inside the module that declares a datatype, Agda applies the module's
parameters to a constructor already, so written hidden arguments start at
the datatype's own parameters. agx gave them to the first parameter of
the constructor's full telescope. `TwistedArrow.agda:50:45` writes
`mor⇒ {A} {C}` for the source and target of `Morphism⇒`, and agx gave `A`
to the level parameter `o` of the file module. Seven agda-categories
modules stopped there.

## What Agda does

`getDefFreeVars` and `getModuleFreeVars`
(`Agda/TypeChecking/Monad/Signature.hs`) count the context variables a
definition takes from the context: the size of the telescope of the innermost module that both the current module and the
definition's module are inside. Anonymous modules have fresh names, so a
sibling `module _ (B : Set)` shares nothing with the one that declared the
datatype.

## What agx does

Globals already carry this count as their scope `prefix`, which
`Imports.retag` lowers when a module closes. A `Constructors` entity has no
prefix. Instead of changing that shared variant, each state keeps
`sections`, the modules open at the current point, innermost first, with a
session-wide number and the context level their parameters end at. The
file module and every module that `Declarations.enclosed` opens push an
entry. `Datatypes.data_header` records the sections open where a datatype
or record type is declared. `Session.shared_parameters` finds the innermost
of them that is still open and returns its level, bounded by the context.
`Heads.constructor_fields` takes those parameters from the expected type
when it gives them, and from the context slots otherwise, and starts the
written hidden arguments after them.

A constructor checked after its sections closed, such as one postponed to
the end of a module, falls back to fewer shared parameters, which is what
agx did before.

## Evidence

- `datatypes` tests cover a constructor inside its module, from outside
  with the module parameter written, inside a nested module, from a
  sibling anonymous module, a record constructor, and an imported
  datatype. A rejected case gives the module parameter where the datatype
  parameter belongs. Agda 2.8.0 accepts and rejects the same programs.
- `Category/Construction/TwistedArrow.agda` now checks. The testbox
  corpus run recorded in
  [record 0574](0574_hidden_projection_copies.md) covers both changes:
  agda-categories went from 411 to 424 of 502, and no module of
  agda-categories, the standard library, or the Agda fixture was lost.
  Five of the gains need this change: `TwistedArrow`,
  `Functor/Instance/Twisted`, `Diagram/Coend/Colimit`, and the `Wedge` and
  `Cowedge` properties.
