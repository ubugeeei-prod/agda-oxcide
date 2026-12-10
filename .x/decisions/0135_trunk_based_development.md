# Integrate parallel work on main

Use short worktrees for independent edits and test runs. Each lane starts
from the same recent main commit and owns named files. The integration
owner reviews each completed increment, checks its interaction with what
landed first, and pushes small Conventional Commits to main.

The first parallel wave separates lexical capture in elaboration, strict
primitive semantics, and repeatable compatibility measurement. These
lanes can reproduce their failures and exercise their implementations
independently. Share the pinned developer toolchain while keeping build
directories local to each checkout.

Recheck the exact integrated revision. Record actual corpus outcomes
separately from the upstream oracle smoke checks. A worker report supplies
evidence for review, and the combined checkout supplies the trunk result.

A newer push supersedes earlier CI for the same ref. Keep manual runs in
a separate concurrency group so a push does not replace an explicitly
requested verification or benchmark run.
