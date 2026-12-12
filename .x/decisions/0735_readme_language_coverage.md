# Keep README language coverage in sync with feature snapshots

The root README had a historical corpus table and no current language
totals. Generate its marked summary from the same per-chapter counts as
the matrix. Divide ordinary agreements by every case, including those
without a record. Count known wrong acceptances separately. Package
acceptance and instrumented line and branch coverage are independent
measurements and must name their actual revisions.

`./x feature-matrix` updates only the marked section of the root README.
`./x check` detects a stale summary during its workspace audit. Missing,
repeated or reversed markers fail without writing the README. Tests cover
both verdicts, unrecorded cases, idempotence and preservation outside
the markers. Regenerating the 1,067 cases at 66e1c548 left the README
byte-for-byte unchanged.
