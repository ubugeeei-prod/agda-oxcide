#!/bin/sh
set -eu

# Platform bootstrap only. Development tasks are implemented in .x/x.ml.
case "$0" in
    */*) CDPATH= cd -- "${0%/*}" ;;
esac

if [ -f _build/default/.x/x.exe ] && [ -x _build/default/.x/x.exe ]; then
    exec _build/default/.x/x.exe "$@"
elif command -v nix >/dev/null 2>&1; then
    exec nix run .#x -- "$@"
elif command -v ocaml >/dev/null 2>&1; then
    exec ocaml -I +unix unix.cma .x/x.ml --system "$@"
elif command -v opam >/dev/null 2>&1; then
    exec opam exec -- ocaml -I +unix unix.cma .x/x.ml --system "$@"
fi

printf '%s\n' 'x: install Nix or OCaml and opam to bootstrap development tasks.' >&2
exit 1
