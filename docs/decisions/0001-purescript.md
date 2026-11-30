# 0001: PureScript for the engine

Date: 2026-11-30. Status: accepted by the owner.

## Context

`vision.md` names PureScript as attractive and TypeScript with a functional
ecosystem as viable, and asks for the choice to be weighed against the
project's needs. The engine is three tree transformations (grammar AST to
diagram AST to positioned primitives), a layout algebra with laws to state
and test, and serializers. It has almost no IO.

## Decision

PureScript 0.15.16 with spago 1.0.4, package set `registry 81.0.0`, and
purs-tidy 0.11.1. Tests use `spec` with `spec-node`; property and law tests
will use `quickcheck` and `quickcheck-laws` when the first one is written.

## Reasons

- Sum types with exhaustive matching and no `null` are the language's
  default, not a discipline. The grammar and diagram ASTs are large sum
  types, and a missed case should be a compile error.
- Type classes with laws (`Semigroup`, `Monoid`, `Functor`) are native, and
  `quickcheck-laws` tests them. The vision asks which layout operations
  admit lawful instances; that question is cheap to ask here.
- Purity is enforced by types: a function without `Effect` in its type
  cannot do IO. In TypeScript it would rest on lint rules.
- Open rows give the requirement and error discipline of
  purescript-rows-and-newtypes directly.
- The output runs on Node and in a browser, so a later web viewer needs no
  second implementation.
- The toolchain on this machine matches the versions the house PureScript
  skills were checked against, and Waxwing already runs a PureScript target
  through tarlatan, so the sandbox and check path is known.

## Costs

- A smaller ecosystem: no maintained SVG or font-metrics library to lean
  on. Neither is needed in the core; SVG is a small serializer, and metrics
  are a capability passed in.
- Fewer agents and reviewers write PureScript well than TypeScript. The
  vendored skills and the strict build carry part of that load.
- Strict evaluation: `where` values are computed on every call
  (readable-functional-code rule 3), and recursion that grows with the
  input must be a tail call.

## Alternatives

TypeScript with Effect v4: the owner's other projects use it, and its
tooling is stronger. Rejected because exhaustiveness, purity and lawful
classes would rest on lint and convention instead of the compiler, and the
engine needs almost none of Effect's runtime.
