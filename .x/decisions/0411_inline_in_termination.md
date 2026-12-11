# Look through INLINE functions when checking termination

`Relation.Binary.Construct.Add.Infimum.Strict` defines
`<₋-accessible[_] = acc ∘ wf-acc` with `wf-acc` in its `where` block calling
back. The standard library marks `_∘_` with `{-# INLINE _∘_ #-}`. Pinned
Agda 2.8.0 accepts this, and it rejects the same file without the pragma,
because the bare `wf-acc` argument relates nothing. Agda's termination
checker inlines such functions and treats lambdas at the start of a clause
body as further parameters.

The INLINE pragma now records a function in the session, and import
snapshots carry the set. During termination checking only, a call to a
recorded function defined without patterns is replaced by its body with
the arguments substituted. A call that lacks arguments gets lambdas for
the missing ones. Head beta redexes that this exposes are reduced the
same way. No other definition is unfolded, so evaluation cannot remove a
call. When the body would drop an argument that holds a call to the
group, solved metavariables in it included, that call is not inlined.
Agda accepts `f x = const zero (f x)` with `const` inlined; agx keeps
rejecting it. A body that starts with lambdas, also after inlining, gives
the function further parameters, and its arity for incoming calls counts
them. Calls with fewer arguments relate the missing ones as unknown.

The colocated equations in `termination.agda` check a mutual definition
through an inlined composition. Pinned Agda and agx both accept it, and
the unit tests reject the composition without the pragma, an inlined
call that does not descend, and a dropped recursive argument. At the
pinned revision, `Infimum.Strict`, `Extrema.Strict`, `Data.W`,
`Data.W.WithK`, `Data.Container` and `Data.Container.FreeMonad` check.
The 32 AVL modules now stop at `Data.Tree.AVL.Indexed` 57:30.
