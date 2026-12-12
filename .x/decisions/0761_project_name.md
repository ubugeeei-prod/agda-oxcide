# Use agda-oxide for the project and agx for the command

The owner chose the English spelling of oxide for the repository,
processor directory and public site. Keep `agx` as the installed command
and the existing Dune package names. Keep the same repository and history.
The public site is now at <https://ubugeeei-prod.github.io/agda-oxide/>.
[GitHub's redirect rules](https://docs.github.com/en/repositories/creating-and-managing-repositories/renaming-a-repository)
exclude project sites, so publish the tested site at its new base path.

Update the verification inventory, build targets, CI path filters, replay
commands, source links, snapshot paths and browser expectations together.
Historical raw reports, mutation output, patches and profiles keep the
paths used at their measured revisions. Their accompanying documentation
links to today's source layout.

The design handoff keeps its artwork, licenses, fonts and relative layout.
Update the project spelling in the metadata and asset references. The
second line now puts the dot of the i under the g. Increase line height
to keep those glyphs separate in the landing page and Playground. Render
the README banner again at 1280 × 540 with the site's Archivo font,
engraving and stone texture. The previous banner is available in the
[original decision's history](0653_readme_brand_hero.md).

## Reusing instrumented builds after the move

A coverage run in a checkout with an existing mirror failed because
Dune found two definitions of the same workspace package. The mirror
updates changed files but does not delete older sources. Both the
coverage and mutation commands share this copying behavior.

Give each command a new root below its own ignored build directory,
`_build_cover/oxide` and `_build_mut/oxide`. This avoids deleting files
from previous runs and retains incremental rebuilds in the new roots.
The UTF-8 coverage smoke test reached 86 lines and 96 outcomes. The
index mutation suite detected 174 of 255 mutations with 81 survivors,
zero exclusions and no timeouts. Its survivor list is unchanged after
accounting for the processor path. A general way to retire stale copied
sources after arbitrary moves is still open.
