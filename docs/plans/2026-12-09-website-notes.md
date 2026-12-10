# Notes: a free, open-source diagramming website

Status: notes for a later decision (owner, 2026-12-09; revised
2026-12-10 after the owner's direction below). Nothing here is
approved. It belongs to `vision.md`'s Phase 5, "Optional application
layer", and would start with a design pass, as Phases 2 and 3 did.

## What the owner asked for

An open-source website for sentence diagramming that does not aim to make
money, more accessible than writing the JSON analysis by hand, costing no
more than $2 or $3 a month. A rate-limited server running the NLP parser
is one possibility.

## Direction (owner, 2026-12-10)

- **Entirely on GitHub.** The site should run on GitHub Pages alone, so
  everything runs in the visitor's browser: Pages serves static files
  only, and GitHub Actions cannot answer a visitor's request.
- **Visitors' own Claude keys are unlikely to appeal** to anyone, so
  that path (option 1 below) is no longer the lead.

- **A candidate diagram only on request, labeled as a rough guess**
  (owner, 2026-12-10). The parser's suggestion is iffy (about half of
  Phase 2 usable in the spike), and the page says so plainly wherever
  it offers one: a starting point to correct, never an answer.
- **A visual editor synced with the analysis** (owner, 2026-12-10). The
  diagram and a structured, what-you-see-is-what-you-mean view of the
  analysis (the AST the JSON spells) are two views of one tree: an edit
  in either updates the other. The analysis stays the single source of
  truth; the diagram is always redrawn from it, never edited as
  geometry.

## Why it can be cheap

Pinnule's core is pure: decoding, validation, notation, layout and SVG
run in any JavaScript engine. The drawing side can therefore be a static
site that draws in the visitor's browser and is hosted free on GitHub
Pages, as the current Pages site is. Only turning a typed sentence into
an analysis might need a server.

## The site (free)

- Static hosting on GitHub Pages.
- The PureScript core compiled for the browser, plus a small browser
  runtime that loads the font metrics by HTTP instead of from files. The
  architecture keeps that in `Runtime`, `Program` and `Facade` (AGENTS.md,
  layers), so the core does not change.
- The main screen: type a sentence, see the diagram, and correct the
  analysis by pointing and clicking ("this phrase modifies *walked*, not
  *road*"), not by editing JSON. This editor matters more than any
  parser: parsers and models both get Reed–Kellogg readings wrong
  sometimes, and the CoNLL-U bridge refuses or gives alternatives where a
  parse does not settle the analysis. A guessed analysis is a starting
  point to correct.

- **Building with no parser at all.** The visitor types a sentence and
  builds the diagram by clicking: the verb, then the subject, then each
  modifier's attachment. Slower than correcting a guess, but it needs
  nothing beyond the editor, works for every construct Pinnule draws,
  and suits teaching, which is Reed–Kellogg's audience.
- **Sharing without storage.** The analysis can be encoded in the URL,
  so a diagram is shared with nothing kept anywhere.

## From sentence to analysis, cheapest first

1. **Visitors bring their own Claude key.** The page calls the Anthropic
   API from the browser with the visitor's key and the existing analysis
   skill (`skills/pinnule-analysis/`). Most accurate: the skill matched
   all 82 records in P2-T08's last run. No cost to the owner; visitors
   need an API key.
2. **A parser in the browser.** Free per request, with a large first
   download. lex00/sentences runs a 72 MB constituency parser in the
   browser (Phase 2 design, "Prior art"), so it is feasible. A UD
   dependency parser in the browser is less settled; UDPipe compiled to
   WebAssembly is the likely candidate. Needs a short spike.
3. **Stanza on a server that scales to zero.** For example Google Cloud
   Run, at most one instance, with a budget alert; billed only while it
   runs, so light traffic may stay inside the free allowance. Costs: a
   cold start of perhaps 10 to 20 seconds while the model loads; a rate
   limiter in the service; care against abuse. A cheap always-on VPS with
   enough memory for Stanza tends to cost a little over $3 a month.
   Current prices need checking before choosing.

Options 1 and 3 fall outside the owner's 2026-12-10 direction (option 1
unlikely to appeal; option 3 needs a server). Option 2 is the path.

## A parser in the browser: UDPipe 1 in WebAssembly

- **No transpilation.** C++ compiles to WebAssembly directly (clang's
  `wasm32` target; Emscripten is the usual toolchain, with the C++
  standard library and a virtual file system). UDPipe 1 is plain C++
  with no dependencies beyond the standard library; UDPipe 2 is Python
  on TensorFlow and is out.
- **The porting work:** fetch the model's bytes over HTTP and hand them
  to UDPipe's loader (through Emscripten's file system or a byte
  stream); expose one function, sentence in and CoNLL-U out (`embind`
  or a plain C function), so the existing CoNLL-U bridge does the rest;
  let WebAssembly memory grow to hold the model; run single-threaded,
  which avoids the cross-origin isolation headers Pages cannot set.
- **Unknowns for a short spike:** the size of the binary plus the
  English model; parse time in the browser; whether a WebAssembly build
  already exists; the models' license (believed CC BY-NC-SA, acceptable
  for a free site with attribution and share-alike honored, to be
  confirmed); accuracy against the Phase 2 and Phase 3 corpora, since
  UDPipe 1's models are older and weaker than Stanza's.
- **Project cost:** a C++ build step and a second toolchain, so it needs
  a dependency-intake record and its own design pass.
- **Other browser options, judged weaker:** a small language model in
  the browser (gigabyte downloads, WebGPU, doubtful quality); Stanza
  (needs PyTorch, not practical in a browser).

**Spike result (2026-12-10).** A Claude agent ran the spike outside
the repository; its report and artifacts are in
`~/Desktop/pinnule-website-spike/REPORT.md`. In short:
- The port works with no UDPipe changes: about 0.2 MB of code
  compressed, output identical to the native build, the model loaded in
  0.7 to 1.3 s in Chrome and about 5 ms a sentence. An npm package,
  `udpipe-wasm`, already does the same; our own pinned build is about 40
  lines plus flags.
- The models are 8.9 MB (GUM) or 16.3 MB (EWT), incompressible, and
  licensed CC BY-NC-SA 4.0 (confirmed on ÚFAL's and LINDAT's pages).
- Accuracy is the weak point. Through Pinnule's bridge on the Phase 2
  corpus, 16 (EWT) or 18 (GUM) of 31 sentences come out usable, against
  24 for Stanza, once the bridge reads UDPipe's possessive form. Short
  literary verbs tagged as nouns are the main failure.
- Verdict: a qualified go, as an optional suggested first guess behind
  the editor, GUM preferred; next, a dependency-intake record, the
  bridge's possessive form, and a phone and Safari test.

**Pages limits** (confirmed in the spike: site at most 1 GB, files
blocked above 100 MiB, soft bandwidth 100 GB a month; GitHub release
assets fail CORS from a browser, so the model is served from Pages
itself).

**Pages limits as first noted (from memory): about 1 GB
per site, no file over 100 MB, a soft bandwidth limit of about 100 GB a
month. A model of tens of megabytes fits; heavy traffic could approach
the bandwidth limit.

Supervising session's recommendation (2026-12-10): the static site, the
click-to-correct editor with building from scratch, and URL sharing as
the core, all on Pages at $0; then the UDPipe spike, and if it holds up,
its parse as the starting guess the editor corrects.

## Size and timing

- Work: the browser runtime and build, the editor (the bulk), the site's
  pages, and the chosen parse path: perhaps four to six tranches, each
  about the size of a construct tranche.
- Timing: after Phase 3, or earlier in a reduced form covering only what
  draws today.
- Licensing: Stanza is Apache 2.0; its English models are trained on UD
  treebanks under CC BY-SA, fine for a free service with attribution.

## Open questions for the owner

- When: after Phase 3, after Phase 4, or a reduced version sooner?
- Whether to run the UDPipe spike, and when.
- Whether the site keeps sentences or analyses at all (privacy: the
  simplest site, with URL sharing, stores nothing).
