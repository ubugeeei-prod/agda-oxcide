# Keep existing checkouts through the rename

Document the [migration](../../CONTRIBUTING.md#updating-an-existing-checkout-after-the-rename)
alongside setup. The [project rename](0761_project_name.md) changes the
Git remote and the processor's path inside the checkout. Neither change
requires moving the checkout itself. Leaving it in place preserves paths
to local tools. Contributors with forks should target the project remote
and retain their own push destination.

The old and new HTTPS remotes both advertised `6c7a9ac9` on `main`. A
disposable checkout at `130dc2eb` changed its remote URL, fetched `main`
and fast-forwarded to `6c7a9ac9` with a clean working tree.
With the existing pinned switch, `dune build -j 2 .x/x.exe agda-oxide/bin/agx.exe`
succeeded. The rebuilt CLI checked both definitions in
`.x/fixtures/owned/identity.agda` and `./x --plan check` selected the native
verifier.

The previous Playground URL returned HTTP 404. Both the new site and its
Playground returned HTTP 200. Keep the new links next to the remote
commands because [GitHub's repository redirects](https://docs.github.com/en/repositories/creating-and-managing-repositories/renaming-a-repository)
exclude Pages project sites.
