-- | Drawings P3-T02c's sixth correction keeps, by their SHA-256 hashes in
-- | both metrics, drawn as `Test.CorpusHashes` draws its rows:
-- |
-- | - fork conjuncts holding an object or phrase relative clause, or a
-- |   subject one, and no relative adverb, as P3-T02b drew them (Codex
-- |   re-gate mxkqa5kd-9stqx5, F1): the line a conjunct holds for its
-- |   pending clauses moved "bells" and "drums" right in the first, by
-- |   20.72 in EB Garamond, though nothing of the clause came near the
-- |   line the fork draws. Before G2a, the base (3a22484) placed
-- |   "bells" at x=204.95.
-- | - D12 to D14 as the owner approved them (correction 5's tree).
-- |
-- | The hashes pin the G2e1 geometry except for the closing subject
-- | drawn with light arms tucked into its lines, and D14 in EB Garamond,
-- | whose relative clause's subject "seeds" now stands its last modifier
-- | close beside the divider (G4c). In the fixed metric the raised
-- | "when" holds the predicate, and the divider with it, 1.62 tall
-- | letters past that slant, beyond the close line's 1.2, so D14 keeps
-- | its bytes there. The drawings go to
-- | `.build/kept/<metric>/<ID>.svg`.
module Test.KeptDrawings (keptDrawingsSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Data.String (joinWith)
import Data.Traversable (for)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', readTextFile, writeTextFile)
import Test.CorpusHashes (fixedOf, garamondOf, sha256Hex)
import Test.Deferred (deferred)
import Test.FontDisk (garamondDrawerFiles)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | An analysis document by a name of its own.
type Drawn = { id ∷ String, text ∷ String }

keptDrawingsSpec ∷ Spec Unit
keptDrawingsSpec = describe "drawings correction 6 keeps" do
  it
    "pins the object, phrase and subject relatives on fork conjuncts"
    $ deferred \_ → hashesOf forkRows >>= (_ `shouldEqual` forkHashes)
  it "pins D12 to D14 after the G2d solve"
    $ deferred \_ → do
        rows ← liftEffect (for [ "D12", "D13", "D14" ] corpusRow)
        hashesOf rows >>= (_ `shouldEqual` corpusHashes)
  where
  corpusRow id = { id, text: _ }
    <$> readTextFile UTF8 ("docs/corpus/phase-3/" <> id <> ".json")

-- | Each row's hash line, `<metric> <ID> <hash>`, EB Garamond first.
hashesOf ∷ Array Drawn → Aff (Array String)
hashesOf rows = do
  files ← liftEffect garamondDrawerFiles
  garamond ← for rows (written "garamond" (garamondOf files))
  fixed ← for rows (written "fixed" fixedOf)
  pure (garamond <> fixed)

-- | The row's drawing by the drawer given, written under the metric's
-- | directory; its hash line.
written
  ∷ String → (String → Either String String) → Drawn → Aff String
written metric documentOf row = do
  liftEffect (mkdir' directory { recursive: true, mode: mkPerms all all all })
  either refuse writeOne (documentOf row.text)
  where
  directory = ".build/kept/" <> metric
  refuse reason = fail (row.id <> ": " <> reason) $> ""
  writeOne svg = do
    liftEffect (writeTextFile UTF8 (directory <> "/" <> row.id <> ".svg") svg)
    pure (joinWith " " [ metric, row.id, sha256Hex svg ])

-- | The fork conjuncts' rows: a relative clause on the first or the last
-- | of two objects, on the first of two subjects, a subject relative, and
-- | a phrase relative.
forkRows ∷ Array Drawn
forkRows =
  [ { id: "bells-first", text: bellsFirst }
  , { id: "bells-last", text: bellsLast }
  , { id: "bells-subject", text: bellsSubject }
  , { id: "men-who", text: menWho }
  , { id: "bells-with-which", text: bellsWithWhich }
  ]

-- | The hash lines for `forkRows`.
forkHashes ∷ Array String
forkHashes = linesOf (map _.id forkRows)
  [ "746b2999a05a99de93520005945e2e7882e9d0e6cfc0661c405d353cc1897b6b"
  , "ba8d01d398bbee04ef25b375158e67c04ee52f7cb68e513202b536ab2623ba40"
  , "9a0b9db9593b363ae6e2584b56f6005f88afe8538b29595bac432e956913dc57"
  , "7cc619254fdded3349028e9a375850379c904f7e226e25cd5d1424f0d4edbe4a"
  , "3595691cc38c6da74bcef8a7ec4913d8d5ba3cadcef882623799456898ad7604"
  ]
  [ "fb690ea584c2257fda5dc9c5e3ccfa87868ad48018bff3dca342a20bf0ad0408"
  , "9cdcf6b18cd0d7fcc4b79bcd3899b1f605550095e9e738c99a1d796b3c66a36b"
  , "4991999d66669f310dfa80e7c3ad5ce506a17e238f99122c3ec903f44643f49a"
  , "6469120c4a7cc7948d531db5440ac105cb1ef311928eacd2e16b890d71836cdd"
  , "0d74e1d4ab7fc369d523e5ef6490e3ff1eb8f9d5d7be9d62fd74b173bc6d003c"
  ]

-- | The hash lines of D12 to D14.
corpusHashes ∷ Array String
corpusHashes = linesOf [ "D12", "D13", "D14" ]
  [ "0968efcfc28d75dccdc586c72abcc09349a983eea8f79d5501fe238957e74b89"
  , "e0893727fcafc48bff1d64397e0e16cd109e17051edd796ffd7708f20e3811b9"
  , "c2db262274818174ac0b86dbeb0903bcc839bad6e2a0dba0d0c8400b0e63188c"
  ]
  [ "48d9d85febf3f3038f74fa95016441afbe560dd9479cb174741a500f1a735bce"
  , "4b5e9efa29618d89b01c436ff80d7fa18eb6aed6c9a30f76195402fe0754e8ca"
  , "79d92cc436c25ad4a45f6c410b41ff64f7be73ec45e1d027e3371610bb9e105a"
  ]

-- | The hash lines of the rows named, given their EB Garamond hashes and
-- | then their fixed-metric ones, in the same order.
linesOf ∷ Array String → Array String → Array String → Array String
linesOf ids garamond fixed = Array.zipWith (lineOf "garamond") ids garamond
  <> Array.zipWith (lineOf "fixed") ids fixed
  where
  lineOf metric id hash = joinWith " " [ metric, id, hash ]

-- | "They rang bells that we saw and drums." (Codex's F1).
bellsFirst ∷ String
bellsFirst = document "They rang bells that we saw and drums."
  ( subjectThey
      <>
        """ "predicate": { "verb": { "words": ["rang"] },
      "directObject": { "conjuncts": [ """
      <> bellsThatWeSaw
      <> """, { "head": { "noun": "drums" } } ], """
      <> andJoiner
      <> " } } "
  )

-- | "They rang drums and bells that we saw."
bellsLast ∷ String
bellsLast = document "They rang drums and bells that we saw."
  ( subjectThey
      <>
        """ "predicate": { "verb": { "words": ["rang"] },
      "directObject": { "conjuncts": [ { "head": { "noun": "drums" } }, """
      <> bellsThatWeSaw
      <> " ], "
      <> andJoiner
      <> " } } "
  )

-- | "Bells that we saw and drums rang."
bellsSubject ∷ String
bellsSubject = document "Bells that we saw and drums rang."
  ( """ "subject": { "conjuncts": [ """
      <> thatWeSaw "Bells"
      <> """, { "head": { "noun": "drums" } } ], """
      <> andJoiner
      <> """ }, "predicate": { "verb": { "words": ["rang"] } } """
  )

-- | "We met men who sang and women."
menWho ∷ String
menWho = document "We met men who sang and women."
  """ "subject": { "head": { "pronoun": "We" } },
  "predicate": { "verb": { "words": ["met"] },
    "directObject": { "conjuncts": [
      { "head": { "noun": "men" }, "modifiers": [ { "relativeClause": {
        "subject": { "head": { "relative": "who" } },
        "predicate": { "verb": { "words": ["sang"] } } } } ] },
      { "head": { "noun": "women" } } ],
      "joiners": [{ "conjunction": "and" }] } } """

-- | "They rang bells with which we played and drums."
bellsWithWhich ∷ String
bellsWithWhich = document "They rang bells with which we played and drums."
  ( subjectThey
      <>
        """ "predicate": { "verb": { "words": ["rang"] },
    "directObject": { "conjuncts": [
      { "head": { "noun": "bells" }, "modifiers": [ { "relativeClause": {
        "subject": { "head": { "pronoun": "we" } },
        "predicate": { "verb": { "words": ["played"], "modifiers": [
          { "phrase": { "preposition": "with",
            "object": { "head": { "relative": "which" } } } } ] } } } } ] },
      { "head": { "noun": "drums" } } ], """
      <> andJoiner
      <> " } } "
  )

subjectThey ∷ String
subjectThey = """ "subject": { "head": { "pronoun": "They" } }, """

-- | "bells that we saw", a noun phrase.
bellsThatWeSaw ∷ String
bellsThatWeSaw = thatWeSaw "bells"

-- | The noun given, then "that we saw", a noun phrase.
thatWeSaw ∷ String → String
thatWeSaw noun = """ { "head": { "noun": """
  <> show noun
  <>
    """ }, "modifiers": [ { "relativeClause": {
    "subject": { "head": { "pronoun": "we" } },
    "predicate": { "verb": { "words": ["saw"] },
      "directObject": { "head": { "relative": "that" } } } } } ] } """

andJoiner ∷ String
andJoiner = """ "joiners": [{ "conjunction": "and" }] """

-- | A format 2 document of the sentence with one analysis, whose fields
-- | are given.
document ∷ String → String → String
document sentence fields = """{ "format": 2, "sentence": """
  <> show sentence
  <> """, "alternatives": [ { """
  <> fields
  <> " } ] }"
