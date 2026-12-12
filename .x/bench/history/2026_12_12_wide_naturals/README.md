# Natural arithmetic through the checker

The [paired milliseconds](check_ms.csv) compare afc610b7 with the same
tree plus the natural promotion changes, using the pinned OxCaml dev
build on Apple M2 Max. Each process checked Data.Nat.Properties from
the standard library with its src directory on the include path. All
runs exited successfully with the same 2,099 definitions. After two
warmup pairs, ten pairs alternating which binary ran first gave median
wall times of 394.30 and 393.05 ms. This is a control for ordinary
inputs. The difference is too small to claim a speedup.

The added boundary equations in eval.agda also passed Agda 2.8.0 with
double checking. The former executable could not check these inputs, so
a speed comparison for them would compare different outcomes.
