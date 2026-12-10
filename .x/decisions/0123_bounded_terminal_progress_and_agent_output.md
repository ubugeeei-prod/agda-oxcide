# Bounded terminal progress and agent output

Replace the interleaved stream of completed groups and long behavioral names
with one bounded activity line. It reports completed group/test counts and a
short group name. Final phase summaries remain visible. Redirected rich output
is rate-limited to one activity line per second. Raw test-event prefixes and
behavior descriptions never enter the activity line.

Human output uses blue phases, cyan activity, green success, and red failure.
Automatic color requires a terminal and respects `NO_COLOR` and `TERM=dumb`.
`--color always` and `--color never` override that policy.

AI agents use `--output compact --color never`. This preserves totals, elapsed
time, exit status, and the complete log location, suppresses per-proof chatter,
and limits displayed failure excerpts to 1,600 characters. Full separate streams
still retain every named behavior. Environment variables provide defaults;
explicit flags win. Output presentation does not decide a child's status.

Tests use an injected clock to check rate limiting without sleeps. They cover
split and interleaved streams, counts, long activity names, absence of raw case
lines, color/reset codes, color policy, and failure presentation. The safe model
states count aggregation and color-policy laws, not native terminal refinement.
