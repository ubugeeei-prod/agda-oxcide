# Exercise semantic checks through their callers

The native coverage report left kernel branches untested when a solver
supplies a core term directly. Use the solver callback in `Check.run` so a
rejected candidate must leave the goal unsolved, with the expected diagnostic.
This also checks that the test input reaches a goal before rejection.

- Check both endpoints of constant paths independently and distinguish a
  circle loop from a path in a different family.
- Pair each strict or special universe with its successor and a wrong sort.
  Reject a function into the dedicated level universe from an ordinary type.
- Exercise word, reflected name and reflected meta literals with and without
  registered builtin types.

The native kernel suite passed all 10 cases, including the new controls.
These are executable checks. Whether a path type can reach the kernel
without an interval registration remains open.

## Renaming

Check a binder tactic that supplies the sole free variable of a function
type. It must use the closure's environment before introduction of the new
binder, and escape when that variable is absent from the solution. Compare
dense and sparse renaming at the argument limit and check both components
of nested projection keys. The native rename suite passed all 21 cases.

## Core state and term comparisons

Fork cached and native evaluators with nonzero hit counters. Check fresh
plan storage and counters in the child and unchanged counters in the parent.
Check the error reported for an absent rule, global or field, and for a
global of the wrong kind. Extend the comparison matrices for literals,
special sorts, erased binders and tactic-only references. The native term
suite passed all 25 cases.

## Postponed family equations

Give a metavariable both a record and a variable repeated in that record.
Check that inversion can still use an independent parameter, cannot use the
duplicated variable, and restores the depth budget in both cases. Also
exercise overlapping and out-of-range projections inside the record. The
native unification suite passed all 120 cases.

## Evaluation

Read special sorts back directly and through a metavariable before and
after solving it. During transport, keep the interval point neutral so
that the path application's family determines whether the domain lives
in a universe. Contrast a path of types with a path of elements. The
native evaluation suite passed all 63 cases.
