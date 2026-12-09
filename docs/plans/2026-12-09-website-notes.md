# Notes: a free, open-source diagramming website

Status: notes for a later decision (owner, 2026-12-09). Nothing here is
approved. It belongs to `vision.md`'s Phase 5, "Optional application
layer", and would start with a design pass, as Phases 2 and 3 did.

## What the owner asked for

An open-source website for sentence diagramming that does not aim to make
money, more accessible than writing the JSON analysis by hand, costing no
more than $2 or $3 a month. A rate-limited server running the NLP parser
is one possibility.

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

Supervising session's recommendation (2026-12-09): the static site and
the click-to-correct editor first, option 1 as the accurate path, then a
free parse path behind it, option 2 if the browser spike works, else
option 3. The owner's cost stays at $0 unless option 3 gets real use,
and the budget alert caps that.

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
- Which parse paths, and whether visitors bringing their own key is
  acceptable.
- Whether the site keeps sentences or analyses at all (privacy: the
  simplest site stores nothing).
