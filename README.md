# pinnule

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)"
      srcset="assets/branding/pinnule-fern-panel.svg">
    <img src="assets/branding/pinnule-fern.svg" width="380"
      alt="A finely divided fern frond, drawn in dark ink">
  </picture>
</p>

The geometry of grammar.

Pinnule is a purely functional engine for rendering Reed–Kellogg sentence
diagrams, written in PureScript.

You give it a grammatical analysis of a sentence as structured data, and
it lays out the diagram and writes it as SVG. It does not parse English;
the analysis comes from a person, or later from a parser or a language
model, and the engine checks only that it is well formed.

The layout is pure and compositional. Each part of a sentence is measured
on its own and placed without knowing where it will end up, so the same
rules draw "Birds fly." and a 97-word records-release authorization, with
no coordinates written by hand.

## Status

Pre-release, at the bootstrap stage: the toolchain, the checks and the
layer rules are in place, and there is no engine code yet. The intent and
the plan are in [vision.md](vision.md).

## Development

You need purs 0.15.16, spago 1.0.4, purs-tidy 0.11.1 and Node 24.2 or
later.

```sh
npm run check    # strict build, formatting, layout, imports, skills
npm run test     # PureScript specs and the checks' own tests
npm run verify   # both
```

The architecture and the rules for contributors, people and agents alike,
are in [AGENTS.md](AGENTS.md). Decisions are recorded in
[docs/decisions](docs/decisions).

## License

MIT. See [LICENSE](LICENSE).
