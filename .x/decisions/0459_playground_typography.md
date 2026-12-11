# 0459: Typeset the playground as a quiet expert tool

The playground from
[`0383_editor_delivery_lanes`](0383_editor_delivery_lanes.md) proved that the checker runs in the browser. Its
page was a generic card with a minimal grammar, a one-line example, and a
diagnostics list below the editor. The owner asked for an "academic modern"
tool. It should be rich in function and restrained in decoration, and it
should not look like a generated template.

## Direction

The page is set like a well-made paper or university-press book. The
hierarchy comes from size, weight, and placement, using sentence case
throughout. It uses no uppercase or letterspaced labels, section ornaments,
gradients, shadows, pills, icons, or decorative rules. Corner radius is at most
2px. A rule appears only between real regions: under the masthead, between
the editor and the side panel, and above the colophon. Tone carries the rest.
The editor sits on a slightly lighter sheet than the surrounding paper.

The layout is a fixed workspace from 60rem upward. A masthead holds the
heading, the examples menu, the theme choice, and the repository link. Below
it, the editor takes the remaining width and a side panel of 20–27rem holds
diagnostics and the input method reference. A colophon closes the page.
Narrower screens stack the editor, the panel, and the colophon, and the page
scrolls. The horizontal gutter is 1.5rem, or 1rem below 30rem.

### Palette

| Role | Day | Night |
| --- | --- | --- |
| Paper | `#f4f2eb` | `#161513` |
| Sheet (editor) | `#fbfaf6` | `#1b1a17` |
| Ink | `#1d1c1a` | `#e6e1d6` |
| Muted text | `#5c5850` | `#a7a194` |
| Faint text, comments | `#716c61` | `#8c8679` |
| Rule | `#e3dfd4` | `#2e2c28` |
| Control edge | `#8f897d` | `#6e6960` |
| Accent: links, keywords, focus | `#25407a` | `#9fb6e2` |
| Error | `#a3271d` | `#ee9283` |
| Warning | `#7d5700` | `#d8b46c` |
| Literals | `#87490f` | `#d8a66d` |
| Holes | `#2b6643` | `#93c9a5` |

All text colors reach WCAG AA (4.5:1) on both paper and sheet. Faint text
measures 4.66:1 on day paper and 4.81:1 on night sheet. The select's edge
reaches 3:1 against its background. `style.css` defines each pair with
`light-dark()`. `src/themes.ts` repeats the values for the two Monaco themes.

The grammar is lexical. It colors keywords and sorts in the accent, literals
in a warm brown, holes in green, and comments and reserved symbols in muted
tones. Names are not classified as types or constructors, because only the
checker knows them. Bracket pair colors, the overview ruler, indentation
guides, and word suggestions are off.

### Type

- Display and headings: Source Serif 4, as a variable font with optical
  sizes. It is a book face with a measured texture at heading sizes.
- Interface text: Source Sans 3, a calm humanist sans from the same family.
- Code, positions, messages, and the readout: JuliaMono. It covers the
  Unicode that Agda source uses, including arrows, quantifiers, blackboard
  letters, mathematical brackets, sub- and superscripts, and Greek. Its
  contextual alternates are disabled, since they would draw `=>` as `⇒` and
  misrepresent the source.

All three are under the SIL Open Font License 1.1. They are installed from
exact-pinned Fontsource packages and bundled by Vite, so the page makes no
font requests to other hosts. The build copies each package's license to
`dist/licenses/`, with the agx, Monaco, and Wasm_of_ocaml notices. Only
JuliaMono Regular is loaded, at about 1 MB. Comments are set upright in a
muted tone, which avoids a synthesized italic.

## Function

- The status readout is a `role="status"` line in monospace. It reads
  "Loading the checker…", "Checking…", "Checked", counts by severity such as
  "1 error", or the failure. Next to it is the time from a request to its
  reply, as measured by the page.
- The diagnostics panel lists severity, the one-based `line:col` position,
  the message, and the source line with the range marked. Each entry is a
  button that selects the range in the editor. Entries from the previous
  revision stay in place, dimmed, while a newer revision is checked.
- The input method translates `\abbreviation` on Space or Tab, following
  the first candidate of Agda's `agda-input.el`. Space is handled after
  insertion, which also covers virtual keyboards. Tab is consumed.
  Translation is a separate undo step.
- The theme follows `prefers-color-scheme` until the reader picks Light or
  Dark. Local storage keeps that choice. A small inline script applies it
  before the first paint.
- Motion is limited to short color and opacity transitions. Under
  `prefers-reduced-motion`, the page drops transitions, the cursor stops
  blinking, and scrolling is immediate.
- The colophon names the build commit from `GITHUB_SHA` or Git. It links the
  bundled license.

## Examples

The opening module covers length-indexed vectors and append, `cong`/`sym`,
equational reasoning, `+-comm` by induction, an absurd pattern, and a
dependent record. It states the length of `_++_` as `n + m`. agx reports
`Vec A n !=< Vec A (n + 0)` at 15:18. Pinned Agda 2.9.0 reports `UnequalTerms`
at `15.18-20`. With `m + n`, both accept the module. The menu adds arithmetic
by induction, Word64 through its Nat view, and an intrinsically typed
evaluator with constant folding. Both checkers accept each.

The Word64 example stays below 2⁶⁴. The native agx at the time of writing
rejected both the literal `18446744073709551616` and the product
`4294967296 * 4294967296` with "literal is outside the supported range", so
the example cannot show wraparound yet.

## Verification

The Wasm worker was built with Wasm_of_ocaml `6.4.1+ox` and Binaryen 126 from
the local Nix store. Then `pnpm check`, `pnpm unit` (7 input method cases),
`pnpm build`, and `pnpm test` (6 Chromium cases against the build under
`/agda-oxcide/`) passed. The browser cases cover these checks:

- On load, the status reads "1 error". The panel shows `15:18` and
  `Vec A n !=< Vec A (n + 0)`, with one error squiggle. Selecting the entry
  focuses the editor. Editing `n + m` to `m + n` gives "Checked", no
  squiggle, and the empty-panel note.
- Each other example in the menu checks without diagnostics.
- The Word64 equality from 0383 still appears and clears.
- `\bN`, `\to`, Space, and Tab produce `ℕ : Set`, `ℕ = Nat`, and
  `twice : ℕ → ℕ`. That module checks. Undo after `\Gl` restores the
  abbreviation.
- Choosing Dark changes the root background and the Monaco theme, and the
  choice survives a reload.

Screenshots at 1440, 1024, 390, and 320 px in both themes were reviewed for
the loading, checked, and error states. The readout showed 53 to 55 ms for
the opening module on the development machine. These are observations
under heavy load, not a benchmark.
