# 0090: A metavariable of a record type is the record's constructor

## Decision

When obligations are settled, a metavariable that is still unsolved and whose
type is a record with eta-equality is equated with the record's constructor
applied to new metavariables for the relevant fields. For a record without
fields that solves it. Records without eta-equality are left alone.

## Rationale

`⊤-reflects = of _` asks for a value of the unit type, which upstream finds
by expanding the metavariable. Every value of a record with eta-equality is
its constructor applied to its fields, so the expansion loses no solution.
Doing it when obligations are settled, not when the metavariable is made,
keeps the common case free of extra metavariables.

Each expansion costs a step of the budget, so a chain of records that never
ends cannot hang the checker.

## Evidence

A named case in `metas_test`: an underscore for the unit type as an argument,
as a hidden argument, as a field, and for records of unit types; a pair with
a field that stays unknown; and a unit type without eta-equality. Upstream
Agda 2.8.0 agrees on each.

`metas.agda` proves that a record without fields has one value, through
records of such records, and that every pair is the pair of its fields.
