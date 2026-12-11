# 0531: Serve a landing page at the site root and the playground below it

The owner designed a landing page for the project and asked for it to be
implemented faithfully. The GitHub Pages site was the Wasm playground alone
([`0459_playground_typography`](0459_playground_typography.md)).

## Decision

The site root is the landing page. The playground moves to `playground/`.
Both pages come from one multi-page Vite build in `apps/wasm_editor/`, so the
existing Wasm editor workflow builds, tests, and deploys them unchanged. The
playground's checker worker and its Wasm assets sit beside the playground
page in `playground/backend/`, and the page resolves the worker against its
own document URL. The build uses `base: './'`, so the same output works under
the project path `/agda-oxcide/`.

The landing page is static HTML and CSS with no script. It has the elements
of the design and nothing else: the `agx` wordmark, links to the
documentation and the repository, the name `agda-oxcide` as the page heading,
the illustration, one sentence, and a documentation link. The documentation
links point to the repository README.

## Evidence for the layout

The owner's prototype requires a ChatGPT sign-in, so its source, fonts, and
assets were not available. Every value comes from the 1564 × 978 reference
screenshot. A script measured the bounding boxes of the text and sampled the
colors, and each change to the page was screenshotted at the same size and
measured again. Set in the candidate typeface below, the page matches every
text box within 2 px:

| Element | Reference box (x, y) | Page |
| --- | --- | --- |
| `agx` | 53–106, 40–68 | 52–106, 40–67 |
| Documentation | 1294–1411, 43–55 | 1295–1412, 43–54 |
| GitHub | 1457–1511, 43–55 | 1458–1511, 43–54 |
| `agda-` | 55–639, 170– | 55–640, 170– |
| `oxcide` | 56–727, –621 | 57–728, –621 |
| Sentence, first line | 54–245, 806–827 | 54–245, 806–826 |
| Read the documentation | 55–245, 895–907 | 55–244, 895–906 |

- Paper: `#62141a` under three SVG noise layers. A fine grain, a fibre
  pattern, and a slow mottle are written as `feTurbulence` data URIs in
  `landing.css`, so the page loads no texture file. The sampled mean of the
  reference background is `rgb(104 27 32)` and the page measures
  `rgb(105 29 33)`.
- Ink: `#dddcd4` for the heading and wordmark and `#e2dbd3` for the smaller
  text. Both exceed 8:1 against the paper, above WCAG AA.
- Heading: 18.4vw up to 18rem, weight 560, line height 0.84, tracking
  −0.048em. Its width is `min-content`, so the name breaks only after the
  hyphen at every size.
- Gutter: 3.4vw, between 1.25rem and 3.35rem.
- Below 56rem the illustration leaves the right side and follows the text, so
  it never sits behind the sentence or the links.

## Open questions

- Typeface. The prototype's font is unknown. A comparison of ten
  OFL grotesques against the screenshot picked Archivo (Omnibus-Type, SIL
  OFL 1.1) at width 85%. Its `t`, `g`, and `a` match the sentence and the
  heading, and the measurements above use it. The owner is asked to confirm
  the font. Until then the page names a local fallback stack and loads no
  font.
- Illustration. The engraving of a bearded scholar holding a sheet and a
  quill has no known source, author, date, or license. The prototype is
  hosted on a ChatGPT site, so the image may be generated. It stays out of the
  repository until the owner supplies the file with its provenance. The page
  reserves its slot at the design's size, 796 × 866 at 1564 × 978 and anchored
  to the bottom right, and marks the slot as a placeholder.
- The design has no link to the playground. It is reachable at
  `playground/`. A third link in the masthead, after GitHub, would fit the
  design if the owner wants one.
