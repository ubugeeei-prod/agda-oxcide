# Remove strictly dominated variables before level subtraction

The five remaining cases from [0579](0579_level_equality_and_differential.md)
have a single unknown with an offset, several rigid variables, or both.
Each known variable on the left occurs at a strictly greater offset
on the right. Under any assignment of the rigid levels, every known
component is therefore strictly below the maximum on the right. The
unknown plus its offset has to equal that maximum. Subtract the offset
using the existing exact solver, which checks every target component.
Charge each search step. Keep equations with another unknown, equal
offsets or non-variable atoms out of this rule.

The generated seed-1 sources and pinned verdicts are unchanged.
Remove the exception list. All 1,500 verdicts now agree. For a separate
check, run the generator with AGX_LEVEL_SEED=2 and AGX_LEVEL_COUNT=4000,
then check each dumped file with Agda 2.8.0. Both accepted 2,992 and
rejected 1,008 with identical verdicts per file. These checks cover
generated level expressions over bare variables. Conversion of compound
atoms still needs the independent fixtures described in 0579.
