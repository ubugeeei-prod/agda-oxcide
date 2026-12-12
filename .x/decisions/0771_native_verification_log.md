# Count native cases when writing the verification report

Only a completed full check writes `verification.json`. Return the successful
background build's log path from `check_all` and pass it to the report writer.
This removes the process-wide case count. Standalone native checks retain the
captured logs without concatenating them for an unused count. Incremental
checks still follow both logs live and skip rereading them for a report.
Both execution paths now share the progress label and capture limits.

The live view and report share the parser for the `N named cases passed`
suffix. The report keeps the existing raw stdout followed by stderr and
uses complete lines, including summaries without a group label. The live
view trims lines, limits display buffers and requires a group name. Reusing
the live total would change the report for those inputs.

## Checks

- `dune build -j 2 @.x/verify/runtest @.x/verify/fmt` passed, including new
  cases for unlabelled, oversized, unterminated and malformed log lines.
- A local OxCaml comparison against the counter at `df483268` matched all
  495,616 ordered stream pairs. Each stream varied eight line prefixes,
  eleven integer tokens and eight endings, including embedded newlines.
- The generated workspace, feature and both upstream rule sets compared
  byte for byte with the same checkout before the change.
