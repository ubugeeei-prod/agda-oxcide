# Replay seeded differentials

The proof lane has 21 seeded differential generators in the elaboration
tests. Each one pins pinned Agda 2.8.0's verdicts on the cases from one
seed. Other lanes keep changing the same areas after a generator is
pinned. A regression can show up first on cases that the pinned seed never
produced, so the pinned tests alone do not show it.

## Decision

`./x replay` runs every generator with fresh seeds, checks each case with
pinned Agda, and lists the cases whose verdicts differ.

- The generators remain the native tests. Each one already writes the
  cases of a given seed to a directory when `AGX_<PREFIX>_DUMP`,
  `AGX_<PREFIX>_SEED`, and `AGX_<PREFIX>_COUNT` are set, and prints agx's
  verdict for each case. The replay reads those verdicts, so it uses the
  same pipeline as the pinned test (`Source_cases.check`), not the
  `agx` executable.
- [`replay_run.ml`](../replay/replay_run.ml) names the generators.
  Its test reads every `AGX_*_DUMP` variable in the elaboration tests and
  fails when a generator is missing from the list or the list names one
  that no longer exists.
- Agda's exit status gives its verdict: 0 accepts and 42 rejects. Any
  other exit, a signal, or a timeout leaves the case undecided and is
  never counted as agreement.
- A case agx accepts and Agda rejects is a wrong acceptance. The command
  exits with status 1 if it finds one or if a generator fails.
  Refusals, where agx rejects and Agda accepts, are listed but do not
  fail the run, because some generators already pin known refusals.
- The cases, Agda's log for each case, and `report.txt` stay under
  `.tools/replay/NAME_SEED/`. That gives the input for `git bisect run`
  directly.

The rewriting generator prints `A` for every successful check, including
checks with warnings, and `R` followed by a single-line diagnostic for a
rejection. Its pinned tests still compare warning masks. Previously the dump
printed those masks too, so replay discarded numeric verdicts and treated an
unclassified warning as rejection. Seed `492107` with 80 cases exposed the
failure after only 49 verdicts were read. The command's executable tests
check the dump of an accepted case with warnings and of a rejected case.

## Evidence

[`replay_run.agda`](../replay/replay_run.agda) proves, over a model of
the verdicts, that the classification agrees exactly when Agda decided
the same way, that each disagreement kind has exactly one cause, that the
four counts partition the cases, and that the run fails exactly when some
case is a wrong acceptance. This is a specification proof about the
model. The native test runs the executable against a stand-in generator
and a stand-in Agda that produce every outcome, including a crash and a
timeout. That is executable conformance for the runner. It is not a
refinement proof.

Replaying seed `492107` at 80 cases per generator with a 12-second oracle
deadline compared 1,680 cases across 21 generators. The checkers agreed
on 1,676 cases, with zero wrong acceptances. The three refusals were one
unreachable clause and two constructor-headed rewrite rules. Agda timed
out on the remaining rewrite case while agx exhausted its checking budget.

At `001eb535`, a fresh run of coverage and rewriting used seeds `492107`
and `492109`, 80 cases per generator per seed, with a 12-second oracle
deadline. All 160 coverage cases agreed, including the earlier unreachable
clause refusal. Of the 160 rewriting cases, 152 agreed, six constructor
rewrite rules were refused by agx and accepted by Agda, and two comparisons
were undecided because Agda timed out while agx exhausted its work budget.
There were zero wrong acceptances in this sample.

At `54d8a200`, both seeds were replayed across all 21 generators with the
same 80 cases per seed and 12-second oracle deadline. The checkers agreed
on 3,358 of 3,360 cases. There were zero wrong acceptances and zero
refusals. The two rewriting comparisons were undecided under the same
limits. The constructor rewrite rules from the preceding sample agreed
with the oracle in this run.

At `e6fd8599`, the same run added seed `492121`. A total of 5,037 of
5,040 cases agreed across the 21 generators. There were zero wrong
acceptances and zero refusals. The three undecided rewrite cases were
`R23`, `R59`, and `R25` in seeds `492107`, `492109`, and `492121`
respectively. Each exhausted agx's work budget and timed out in Agda.
