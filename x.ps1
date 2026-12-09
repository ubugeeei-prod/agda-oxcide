[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]] $TaskArguments
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandArgumentPassing = 'Standard'
$NativeTask = Join-Path $PSScriptRoot '_build/default/.x/x.exe'

Push-Location -LiteralPath $PSScriptRoot
try {
    if (Test-Path -LiteralPath $NativeTask -PathType Leaf) {
        & $NativeTask @TaskArguments
    } elseif (Get-Command nix -CommandType Application -ErrorAction SilentlyContinue) {
        & nix run '.#x' -- @TaskArguments
    } elseif (Get-Command ocaml -CommandType Application -ErrorAction SilentlyContinue) {
        & ocaml -I '+unix' unix.cma .x/x.ml --system @TaskArguments
    } elseif (Get-Command opam -CommandType Application -ErrorAction SilentlyContinue) {
        & opam exec -- ocaml -I '+unix' unix.cma .x/x.ml --system @TaskArguments
    } else {
        [Console]::Error.WriteLine('x: install Nix or OCaml and opam to bootstrap development tasks.')
        exit 1
    }
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
