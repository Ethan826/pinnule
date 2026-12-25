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

Here is Pinnule's drawing of "The king's brave sailors and soldiers
marched swiftly through the narrow streets of Dover, the ancient port and
fortress of the realm." It has every construct Pinnule draws so far: a
compound subject whose shared modifiers hang below the point where its
lines join, a possessive with its own article, nested prepositional
phrases, and a compound appositive in large parentheses.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)"
      srcset="docs/previews/mixed-phase-2-panel.svg">
    <img src="docs/previews/mixed-phase-2.svg" width="760"
      alt="A Reed–Kellogg diagram: sailors and soldiers on two lines joined by a dashed line marked and, closing into the baseline before the divider; The king's and brave hang below; marched on the right with swiftly and the phrase through the narrow streets below it; of Dover hangs from streets, and after Dover a large curved opening parenthesis, the, ancient and of the realm hanging from the line, a fork of port and fortress joined by and, and a large closing parenthesis">
  </picture>
</p>

A simpler one, "The road to hell is paved with good intentions.":

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)"
      srcset="docs/previews/road-to-hell-panel.svg">
    <img src="docs/previews/road-to-hell.svg" width="560"
      alt="A Reed–Kellogg diagram of The road to hell is paved with good intentions: road and is paved on a baseline split by a vertical divider; The and the phrase to hell hang below road, and the phrase with intentions hangs below is paved, with good on a slant below intentions">
  </picture>
</p>

## Status

Pre-release. Pinnule draws one-clause sentences: a subject, a verb, an
optional direct object, modifiers with modifiers of their own ("very
quietly"), prepositional phrases, nested ("the pitch of the musical
note"), compound parts ("James and John study and recite grammar and
arithmetic") and modifiers joined side by side ("the mental, moral, and
muscular powers"), possessives ("his Master's breast"), multiword names
("St. Paul") and appositives, simple or compound. It can also read a
parser's dependency output (below).
Complements and clauses come in Phase 3. The intent is in [vision.md](vision.md), and
the current plan in
[docs/plans/2026-12-01-phase-2-plan.md](docs/plans/2026-12-01-phase-2-plan.md).

## Usage

Write the analysis as JSON, in format 2. Each word sits under its
category: here "Love" is a noun.

<!-- example: love-conquers -->
```json
{
  "format": 2,
  "sentence": "Love conquers.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Love" } },
      "predicate": { "verb": { "words": ["conquers"] } }
    }
  ]
}
```

The whole format is in
[skills/pinnule-analysis/format.md](skills/pinnule-analysis/format.md).

Then build once and draw it:

```sh
npm run build
node bin/pinnule.mjs render love.json > love.svg
node bin/pinnule.mjs check love.json
```

`render` writes the SVG to stdout, or one file per alternative with
`--out-dir <dir>` when there are several. `check` only validates. Errors
go to stderr with the JSON path they concern. The exit status is 0 on
success, 1 for an analysis that is wrong, and 2 for a usage or font
problem.

Pinnule measures words with EB Garamond's metrics, so the drawing is
exact where that font is installed. For a drawing that will be viewed
where it isn't, such as on GitHub, add `--embed-font` to carry the font
inside the SVG. Fonts are configuration: see
[assets/fonts](assets/fonts) and `--font <id>`. Example drawings are in
[docs/previews](docs/previews), with the analysis each one is drawn
from, such as the [first drawing above](docs/previews/mixed-phase-2.json).

### From a dependency parse

Pinnule can also draw from a parser's output, in the CoNLL-U format that
Stanza and UDPipe write (Universal Dependencies v2). A `.conllu` file is
read that way; `-` reads standard input and needs `--from`:

```sh
node bin/pinnule.mjs render parse.conllu > parse.svg
# or from standard input, as a pipe from the parser gives it:
node bin/pinnule.mjs render - --from conllu < parse.conllu > parse.svg
```

Pinnule does not run a parser itself. To parse a sentence with Stanza,
install it once in a Python virtual environment (it brings PyTorch,
about 2 GB) and pipe its output in. The first run downloads the English
model to `~/stanza_resources`:

```sh
python3 -m venv ~/.venvs/stanza
~/.venvs/stanza/bin/pip install stanza==1.15.1
echo "The leaves fall very quietly." \
  | ~/.venvs/stanza/bin/python -c 'import sys, stanza
nlp = stanza.Pipeline("en", processors="tokenize,mwt,pos,lemma,depparse", verbose=False)
print("{:C}".format(nlp(sys.stdin.read().strip())))' \
  | node bin/pinnule.mjs render - --from conllu > leaves.svg
```

`--from json` or `--from conllu` overrides a file's suffix. The bridge
reads one sentence of one clause: a verb with one subject, its
auxiliaries, an object, adverbs and phrases, and nouns with articles,
adjectives, possessives, names and an appositive. Each of these may be
coordinated ("James and John study and recite grammar"), with its
conjunctions, correlatives such as "both … and", and the joiners a list
leaves out.

A basic dependency tree does not say whether a word next to a
coordination belongs to every conjunct or only to the conjunct it hangs
from in the tree: "old" in "the old men and women". Without enhanced edges, each such word gives two
readings, and `render` writes each one to its own numbered file in
`--out-dir`; a sentence with more than four readings is refused. A DEPS
column with enhanced edges (the enhanced graph of Universal Dependencies)
settles each word, giving one reading, when it shows what the conjuncts
share: a word with edges to two or more conjuncts, or a later conjunct
with an edge to the first conjunct's head. A graph of basic edges only
leaves the alternative readings, and a DEPS column that is malformed, or
missing on some rows, is refused.

Anything else is refused by name with status 1: the code, the word's ID
and why, as `compound-sentence at 7: "sang" is a conjunct verb with a
subject of its own, …`. Compound sentences, coordinations nested inside
coordinations, contractions, copula clauses, clauses within clauses,
understood words, spaCy's ClearNLP labels and relations it does not know
(`obl:tmod` is not taken as `obl`) are refused. A parser guesses, so check
its drawing; the JSON analysis stays the main way in, and the place to fix
a parse the parser got wrong.

## Development

You need purs 0.15.16, spago 1.0.4, purs-tidy 0.11.1 and Node 24.2 or
later.

```sh
npm run check    # strict build, formatting, layout, imports, negative
                 # cases, fonts, style, vendored skills
npm run test     # PureScript specs, the fast tier, and the checks' own tests
npm run test:slow  # the slow tier
npm run verify   # all three; CI runs them on every push to a ci/ branch
```

The architecture and the rules for contributors, people and agents alike,
are in [AGENTS.md](AGENTS.md). Decisions are recorded in
[docs/decisions](docs/decisions).

## License

MIT. See [LICENSE](LICENSE).
