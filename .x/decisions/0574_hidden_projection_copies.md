# Copies of projections take the context hidden

agx accepted `Con.R.f Nat r`, where `Con` re-exports a record `R` from a
module applied to its parameter. Pinned Agda 2.8.0 rejects it: the copy
`Con.R.f` takes `F` hidden, so `Nat` is checked against the record type.
The same difference stopped eleven agda-categories modules at
`Diagram/Limit/Properties.agda:77:17`, where `Con.Cone⇒.arr` was given the
category of cones' functor as a visible argument.

## What Agda does

`applySection'` (`Agda/TypeChecking/Monad/Signature.hs`) copies each
definition with `copyDef`. A copy of a proper projection stays a
projection when the arguments stop before the record value, or end with
the variable `0` as the record value. `addConstant` then abstracts the
copy over the context telescope with `hideOrKeepInstance`: every slot is
hidden except instance slots. When the record value is the last slot, that
slot keeps its own hiding. Any other copy takes the context as it is bound.

The section the copy belongs to is not changed: `copySec` adds the new
module with the context's own telescope. So `module f = Con.Cone⇒ G f`
still gives the functor `G` visibly, while `Con.Cone⇒.arr` takes it
hidden.

## What agx does

`Applied_modules.apply` closes a copy that still projects with
`Context.close_projection_copy`, hiding every slot except instance ones,
and keeping the last slot when it holds the record value. Other copies
keep `Context.close`.

agx reads a module's parameters off one of its definitions. For a copy
whose type was closed with hidden slots, the new `Session.section_types`
table keeps the type closed as the context binds the slots, and
`Session.section_reference` reads module applications against it.

Round 2 of the compatibility lane tried hiding the slots of every copy
of a field name. That also hid the record value of copies such as those
that `open IsTotalOrder isTotalOrder public` makes inside a record, which
are no projections in Agda, and it broke standard-library modules. The
rule above follows `copyDef`'s `proj` condition, so those copies keep their
binders.

## Evidence

- `applied_modules` tests cover each case: a hidden copy, the module
  section applied visibly, a copy given the last slot as its record value,
  an instance slot that stays an instance, and a copy given another
  variable, which takes the context visibly. Agda 2.8.0 agrees on all of
  them, including both rejections.
- `Diagram/Limit/Properties.agda` now checks. A testbox corpus run of
  this change together with
  [record 0575](0575_constructor_module_parameters.md), at `--jobs 12`
  against `632ccfa6`, took agda-categories from 411 to 424 of 502 with no
  module lost. Checked locally with this change alone, eight of the gains
  are this change: `Diagram/Limit/Properties`,
  `Diagram/Colimit/DualProperties`, the three `Functor/Hom/Properties`
  modules, `Theory/Lawvere` and its `Instance/Identity`, and
  `Yoneda/Continuous`. The
  standard library stayed at 937 of 1187 and the Agda fixture at 5 of 36,
  with no module lost.
