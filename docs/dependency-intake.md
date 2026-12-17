# Dependency intake

Every dependency gets an entry here before it is added (skill
`dependency-intake`). Versions come from the package set `registry 81.0.0`
named in `spago.yaml`; `spago.lock` pins the rest.

## Library

T01 (exact geometry, primitives and SVG) gave the library its first
dependencies, each declared because a module in `src/` imports it (the
build is pedantic). All are in the package set and add no npm package.

### Core libraries: prelude 6.0.2, arrays 7.3.0, either 6.1.0, foldable-traversable 6.0.0, integers 6.0.0, maybe 6.0.0, numbers 9.0.1, strings 6.0.1

- Why: the standard library that every module stands on. `prelude` for
  the classes and operators; `maybe` for the smart constructors
  (`mkStroke`, `mkDirection`); `either` for `serialize`'s
  `Either (Variant r) String`, which ruling 5 of T01 requires (added with
  the owner's approval of 2026-11-30); `arrays` and `foldable-traversable`
  for the primitives of a drawing and folds over them; `strings` for
  escaping and the XML character check; `integers` and `numbers` for the
  one inexact step, the label angle from `atan2` printed with two decimals.
- Alternatives: none worth weighing. These are the `purescript` core
  libraries, which any other choice would itself depend on.
- Footprint: each is already a dependency of `spec` or
  `language-cst-parser`, so none adds a package to `.spago/p`. Their
  foreign files use only the JavaScript standard library; no npm
  packages.
- License: BSD-3-Clause.

### js-bigints 2.2.1

- Why: `Units` holds a whole number of thousandths of a user unit. An
  `Int` is 32 bits and wraps, and a `Number` stops holding every whole
  number past 2^53, so a bound on each length would not bound a sum.
  `JS.BigInt` binds the engine's own `BigInt`, which is exact at any size.
- Alternatives: `bigints` (its `Data.BigInt` imports the npm package
  `big-integer`; skill purescript-gotchas); an `Int` or `Number`
  representation (rejected above); a hand-written arbitrary-precision
  integer (no published source, and unneeded when the engine has one).
- Footprint: depends only on `integers`, `maybe` and `prelude`, so it adds
  one package to `.spago/p`. Its foreign file `JS/BigInt.js` imports
  nothing; it calls the global `BigInt` (ES2020, in Node 24) and the
  native operators. No npm packages.
- License: MIT.

### variant 8.0.0

- Why: failures are values with open rows (AGENTS.md), so `serialize`
  returns `Variant (SvgErrors r)` with the labels `emptyViewport` and
  `invalidCharacter`, and a caller unions them with its own.
- Alternatives: a closed sum type per module (closed rows, which the
  project's error rule rejects); `checked-exceptions` (builds on
  `variant` and adds effects the pure core does not need).
- Footprint: its dependencies (`lists`, `enums`, `type-equality` and the
  like) were already present for `spec`, so it adds one package to
  `.spago/p`. No npm packages.
- License: MIT.

## Tests: spec 8.1.2 and spec-node 0.0.3

- Why: a test runner with nested specs and readable failures.
  `spec-node` supplies `runSpecAndExitProcess`, which sets the exit code
  that `spago test` and the gates rely on.
- Alternatives: `test-unit` (less maintained); hand-rolled assertions in
  `main` (no reporting, no isolation between cases).
- Footprint: test-only, 71 packages in `.spago/p` in all, every one from
  the package set and none from npm. `spec-node` brings the most: `optparse`
  and the `argonaut` codecs for its command line, and the `node-*` bindings.
  None reaches the library, which declares only the packages listed
  under "Library", and `pedanticPackages` keeps it that way.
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

## Tests: quickcheck 8.0.1 and quickcheck-laws 7.0.0

- Why: T01's facts are laws and properties over generated values (the
  units, offset and box semigroups, the point and offset laws, segment
  bounds in any order). `quickcheck` supplies `Gen` and `quickCheckGen`;
  `quickcheck-laws` supplies `checkSemigroupGen` and `checkMonoidGen`,
  the `Gen` variants that take a generator instead of an `Arbitrary`
  instance (purescript-gotchas), so `Units` needs no orphan instance and
  its generator can reach past 2^53.
- Alternatives: hand-written law properties over `quickcheck` alone
  (repeats what `quickcheck-laws` already publishes); one hand-picked
  example per law (the counterexample T01's test table rejects).
- Footprint: test-only. `quickcheck` adds `console` 6.1.0, `lcg` and
  `random` to the lockfile; `console` is a dependency of both
  `quickcheck` and `quickcheck-laws`, and its foreign file calls the
  host's `console` and imports nothing. Their other dependencies were
  already there for `spec`. `quickcheck-laws` adds nothing further.
  Every one is from the package set; `random`'s foreign file calls
  `Math.random` and imports nothing. No
  npm packages, and `pedanticPackages` keeps both out of the library.
- License: BSD-3-Clause (`quickcheck`); MIT (`quickcheck-laws`).

The test build also declares `prelude`, `arrays`, `either`, `integers`,
`js-bigints`, `maybe`, `effect` and `variant`, which the specs import
directly; each has its entry above or is part of `spec`'s footprint.

T02 (grammar AST, diagram AST, notation rules) adds `strings` 6.0.1 to
the test build: the analysis generators join a tree's words into the
sentence they validate against (`Data.String.joinWith`). It is already a
library dependency (entry above), so it adds nothing to `.spago/p` or the
lockfile's package list. T02 declares no new library package; its modules
use only `arrays`, `either`, `maybe`, `prelude`, `strings` and `variant`.

## Tests: node-fs 9.2.0, node-buffer 9.0.0 and aff 8.0.0 (T03)

- Why: T03 ruling 9 has a test write the three reference sentences' SVGs
  to `.build/previews/` for the owner to judge. `node-fs` supplies
  `Node.FS.Sync` (`mkdir'`, `writeTextFile`, `readTextFile`) and
  `Node.FS.Perms`; `node-buffer` supplies the `Encoding` those take
  (`UTF8`); `aff` supplies the `Aff` type that a spec's body runs in,
  named in the preview writer's signature. They are declared because
  the build is pedantic and `Test.Previews` imports them directly.
- Alternatives: writing the files from a Node script in `scripts/`
  (outside this task's scope, and it would need its own copy of the
  drawing); printing the SVGs to the console (no file for the owner to
  open).
- Footprint: test-only, and the library declares none of them. All three
  were already in `.spago/p` and the lockfile's package list as
  dependencies of `spec` and `spec-node`, so nothing new is downloaded.
  The foreign files of `node-fs` and `node-buffer` import only Node's
  built-ins (`node:fs`, `node:buffer`, `util`); no npm packages.
- License: MIT (`node-fs`, `node-buffer`); Apache-2.0 (`aff`).

## Library: ordered-collections 3.2.0 (T03, round 1)

- Why: owner ruling R3 measures each slot as an extent in Kennedy's
  sense, one x-interval per horizontal band, and joins extents band by
  band (`Domain.Extent`). `Data.Map` keys the intervals by band index, so
  `fit` intersects two extents and `merge` unites them with the
  library's `intersectionWith` and `unionWith`, each in time linear in
  the bands.
- Alternatives: a sorted `Array` of bands with a hand-written merge of
  two sorted arrays (more code to get right, and an array copied per
  step); `Data.List` from `lists` (not on the task's package list).
- Footprint: already in `.spago/p` and the lockfile's package list as a
  dependency of packages the build already uses, so nothing new is
  downloaded. It has no foreign files.
- License: BSD-3-Clause.

Apart from that, T03's modules use `arrays`, `either`,
`foldable-traversable`, `js-bigints`, `maybe`, `prelude`, `strings` and
`variant`, all listed under "Library".

## Font: EB Garamond (T04 preparation)

- Why: T04 measures text with a real font's metrics, so the drawing
  matches the font the SVG names. EB Garamond is an open serif close to
  tarlatan.org's look, chosen by the owner on 2026-11-30.
- What is taken: only its metrics, extracted into
  `assets/fonts/eb-garamond/metrics.json` (units per em, hhea ascender and
  descender, the advance of each of its 2091 code points, default
  instance `wght` 400), and its license as `LICENSE.txt`. The font file
  itself is not in the repository, and nothing loads it at run time.
- Source: pinned in `assets/fonts/eb-garamond/source.json` to google/fonts
  commit `f8c1d3d6cc75e30d77130bdcbfbff27e3b6233fe`, with the SHA-256 of
  the font and the license file. `tools/fonts/build.py` rebuilds both
  outputs byte for byte (checked twice on 2026-11-30) and refuses a hash
  mismatch; `scripts/fonts.mjs` checks every entry offline. A font is
  configuration: another font is another directory with a `source.json`.
- Alternatives: a system font named by the SVG (its metrics are not known
  to the engine, and differ by machine); embedding the font in each SVG
  (large files; possible later); a run-time font parser (an npm dependency
  in Runtime for a one-off extraction).
- License: SIL Open Font License 1.1, which permits redistributing the
  license and derived metrics.

## Tooling: fontTools 4.60.2 (owner-side, T04 preparation)

- Why: `tools/fonts/build.py` reads the font's `head`, `hhea`, `hmtx`,
  `cmap` and `fvar` tables with it. Since P2-T04c (owner, 2026-12-02) it also
  instantiates and subsets the font (`fontTools.varLib.instancer`,
  `fontTools.subset`) to write `embed.woff`, the Latin-1 WOFF that
  `render --embed-font` embeds; zlib only, so no `brotli`.
- Footprint: a Python package on the owner's machine, used only to
  (re)build a font entry. Not a dependency of the library, the tests or
  the gates; `scripts/fonts.mjs` and the tests read only the extracted
  JSON.
- License: MIT.

## Library: argonaut-core 7.0.0, foreign-object 4.1.0, tuples 7.0.0 (T04)

- Why: T04 ruling 1 decodes an analysis from JSON, and ruling 2 a font's
  `metrics.json`, in `Format` (pure). `argonaut-core` supplies the `Json`
  type, `jsonParser` and the `caseJson…` eliminators that
  `Format.Json` decodes with; `foreign-object` supplies `Object`, a JSON
  object's fields, which the decoder walks to refuse unknown fields and to
  read the advance table; `tuples` supplies `Tuple` for the category
  tables and the advance entries.
- Alternatives: `argonaut-codecs` (class-based decoding that stops at the
  first failure and reports no path list; ruling 1 wants every failure
  with its path); `simple-json` and `yoga-json` (not in the package set's
  cache, and built on `Foreign`); a hand-written JSON parser (no published
  source, and the engine's `JSON.parse` already parses exactly).
- Footprint: all three were already in `.spago/p` and the lockfile's
  package list (`argonaut-core` and `foreign-object` through `spec-node`'s
  `argonaut-codecs`), so nothing new is downloaded; `spago.lock` gains only
  the workspace's dependency names. The foreign files of `argonaut-core`
  (`Core.js`, `Parser.js`) and `foreign-object` call the JavaScript
  standard library (`JSON.parse`, object iteration) and import nothing.
  No npm packages.
- License: MIT (`argonaut-core`); BSD-3-Clause (`foreign-object`,
  `tuples`).

## Library: bifunctors 6.1.0 (owner review, 2026-12-01)

- Why: `Program` and `Runtime` wrote `either (Left <<< f) Right x` to
  rename a failure; the owner pointed out it is `lmap f x`
  (`Data.Bifunctor`), and `either (Left <<< f) (Right <<< g)` is
  `bimap f g`. Declaring the package lets the code say so directly.
- Alternatives: keep the `either` spelling (correct but hides the
  intent); a local helper (re-implements a published class).
- Footprint: already in `.spago/p` and the lockfile through `either`, so
  nothing new is downloaded; `spago.lock` gains only the workspace's
  dependency name. No foreign files, no npm packages.
- License: BSD-3-Clause.

## Library, outside the pure layers: effect 4.0.0, exceptions 6.1.0, node-buffer 9.0.0, node-fs 9.2.0, node-path 5.0.1, node-process 11.2.0 (T04)

- Why: ruling 6's command line. `Runtime.Files` reads and writes files
  with `node-fs` (`Node.FS.Sync`, `Node.FS.Perms`) in UTF-8
  (`node-buffer`'s `Encoding`), catching each failure with `exceptions`'
  `try`; `Program.Command` joins the fonts root and output paths with
  `node-path`'s `concat`; `Facade.Main` reads `argv` and sets the exit code
  with `node-process`; `effect` is the type all of them run in. The imports
  gate keeps every one of them out of `Domain`, `Features` and `Format`.
- Alternatives: a Node script in `bin/` doing the IO itself (ruling 6 has
  `bin/pinnule.mjs` only import and run `Facade.Main`); `aff` and its
  asynchronous file functions (a one-shot command gains nothing from them).
  Writing to stdout and stderr, and finding the package's root from the
  compiled module's own URL, are a foreign file in `Runtime.Process`
  (`process.stdout.write`, `import.meta.url`), because `node-streams` is
  not on T04's package list.
- Footprint: all six were already in `.spago/p` and the lockfile as test
  dependencies or dependencies of `spec-node`, so nothing new is
  downloaded. Their foreign files import only Node's built-ins
  (`node:fs`, `node:path`, `process`, `node:buffer`). No npm packages.
- License: BSD-3-Clause (`effect`, `exceptions`); MIT (`node-buffer`,
  `node-fs`, `node-path`, `node-process`).

## Tests: foldable-traversable, ordered-collections, tuples (T04)

The test build also declares `foldable-traversable`, `ordered-collections`
and `tuples`, each with its entry above: the font specs build an advance
table as a `Data.Map` from `Tuple`s with `traverse`, and the in-memory
disk of the command-line specs is a `Data.Map`. They add nothing to
`.spago/p` or the lockfile's package list.

## Tests: datetime 6.1.0, lazy 6.0.0, node-process 11.2.0, refs 6.0.0 (P2-T04e)

- Why: P2-T04e's test runner reads each test's duration
  (`datetime`, for the timing report), builds the fixed metric's style
  once on first use (`lazy`), reads `PINNULE_TEST_TIER` and sets the exit
  code (`node-process`, already a library dependency of `Runtime`), and
  shares fixtures built once per run (`refs`).
- Alternatives: a foreign `.js` timer or cache in the tests (no published
  source, and the core rule against foreign files is kept in tests too);
  rebuilding fixtures per test (what P2-T04e removes).
- Footprint: test build only. All four were already in `.spago/p` and the
  lockfile's package list through other packages (`spec`, `aff`,
  `node-fs`), so nothing new is downloaded; `spago.lock` gains only the
  test workspace's dependency names. Their foreign files call the
  JavaScript standard library and Node's `process` and import nothing
  else.
- License: BSD-3-Clause (`datetime`, `lazy`, `refs`); MIT
  (`node-process`).
- Supervising session's record of the owner-approved tranche,
  2026-12-03 (the implementer could not edit `docs/`).

## Tooling: Stanza 1.15.1 (owner-side, P2-T06 fixtures, 2026-12-04)

- Why: the plan asks for captured Stanza fixtures, real parser output in
  CoNLL-U for the corpus sentences and the design's named cases, so the
  UD bridge is tested against what a parser actually emits (punctuation
  tokens, `MISC` fields such as `SpaceAfter=No`, its attachment habits).
  Nothing in the standard library or the project produces UD parses.
- Alternatives considered: hand-written CoNLL-U only (no evidence of real
  parser output; still used for cases a parser will not emit, such as
  enhanced edges, empty nodes and range rows); UDPipe 2 through its
  public web service (no install, but its English models are CC BY-NC-SA
  and the service is a network dependency at capture time); spaCy (emits
  ClearNLP labels, not UD v2; the bridge refuses it by design, and one
  spaCy-labeled fixture can be written by hand).
- Footprint: none in the project. Installed once into a throwaway
  virtual environment outside the repository, with its English model
  downloaded to a directory outside it. Pulls in PyTorch, numpy,
  protobuf, networkx, emoji, orjson, requests, huggingface-hub, tqdm,
  platformdirs, udtools and tomli (about 2 GB with PyTorch). Only the
  captured `.conllu` files are committed.
- Fit: used for one capture run; no import from the project.
- Release cycle and maintenance: Stanford NLP group, regular releases
  (1.15.1 is current). The fixtures record the Stanza version and the
  model package name and version they came from; recapturing is a
  deliberate, reviewed step.
- Security and supply chain: pip installs from PyPI, and the model is
  downloaded from Hugging Face at first use. Run outside the repository
  and the sandbox, never by an implementer step.
- License: Stanza is Apache-2.0. Its English models are trained on UD
  treebanks (English EWT is CC BY-SA 4.0). The fixtures are the model's
  annotations of the project's own public-domain sentences, not copies
  of treebank data; recorded here so the question can be reopened if
  that reading is challenged.
- Pinning: `stanza==1.15.1` exactly, with the model version written into
  each fixture's header comment.

## Rejected: an optional parser package (P2-T07, 2026-12-05)

- Question: the Phase 2 design allowed a separate npm package, loaded by
  dynamic `import()` when present, that runs a parser the user installed
  and returns CoNLL-U, if one is sensible: it installs with one command,
  adds nothing to the base install and needs no model until the user
  asks for one.
- Finding: no parser that writes UD v2 runs in Node. Stanza is Python
  and brings PyTorch (about 2 GB); UDPipe is a C++ binary, a library for
  other languages, or the LINDAT web service, whose English models are
  CC BY-NC-SA and which sends the sentence off the machine; spaCy writes
  ClearNLP labels, which the bridge refuses by design. The npm packages
  for CoNLL-U (`conllup`, `conllu-parser`) read parses but do not make
  them. A Node wrapper around a user-installed Stanza would need a second,
  Python install, so it fails the one-command test, and its tests could
  not run where Stanza is absent.
- Decision (owner, 2026-12-05): no package. Piping is the answer: the
  README gives a pinned Stanza recipe that writes CoNLL-U into
  `pinnule render - --from conllu`, checked by the supervising session
  against the committed captures. Reopen if a UD v2 parser for Node or
  WebAssembly appears with a license that allows redistribution.
