# Dependency intake

Every dependency gets an entry here before it is added (skill
`dependency-intake`). Versions come from the package set `registry 81.0.0`
named in `spago.yaml`; `spago.lock` pins the rest.

## Library

None. The library depends on nothing yet; `prelude` arrives with the first
module that imports it.

## Tests: spec 8.1.2 and spec-node 0.0.3

- Why: a test runner with nested specs and readable failures.
  `spec-node` supplies `runSpecAndExitProcess`, which sets the exit code
  that `spago test` and the gates rely on.
- Alternatives: `test-unit` (less maintained); hand-rolled assertions in
  `main` (no reporting, no isolation between cases).
- Footprint: test-only, 71 packages in `.spago/p` in all, every one from
  the package set and none from npm. `spec-node` brings the most: `optparse`
  and the `argonaut` codecs for its command line, and the `node-*` bindings.
  None reaches the library, whose dependency list is empty, and
  `pedanticPackages` keeps it that way.
- License: MIT.

## Style checker: language-cst-parser 0.14.1

- Why: the style checker in `tools/style` (package `pinnule-style`) decides
  readable-functional-code's rules on a real syntax tree. A text match
  cannot tell code from a comment or a string, and misses a construct
  split across lines.
- Alternatives: the compiler's own parser through `purs` (no library
  interface); regular expressions (rejected above); copying Waxwing's
  `tools/style` (owner's code, no license file, rules stricter than the
  skill; its CST approach was taken, not its code).
- Footprint: tooling only, in its own workspace package. Its direct
  dependencies are core package-set libraries (`free`, `lazy`, `lists`, `st` and the
  like), adding one package to `.spago/p`; no npm packages. The
  library package `pinnule` does not depend on it.
- Fit: `parseModule`, the monoidal folds in `PureScript.CST.Traversal`
  and `rangeOf`. A recovered parse is refused, never checked.
- License: MIT.

## Tooling

- purs 0.15.16, spago 1.0.4 and purs-tidy 0.11.1, installed on the host and
  recorded under `toolchain` in `package.json`. The gates in `scripts/` use
  only Node's standard library (Node 24.2 or later, for `import.meta.main`).

## Planned

`quickcheck` and `quickcheck-laws` (with the `Gen` law checkers, per
purescript-gotchas), with the first property or law test.
