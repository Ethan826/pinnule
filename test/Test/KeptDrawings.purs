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
-- | The hashes pin the G2a unit change. The drawings go to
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
  it "draws a fork conjunct's object, phrase or subject relative as the base"
    $ deferred \_ → hashesOf forkRows >>= (_ `shouldEqual` forkHashes)
  it "draws D12 to D14 as approved"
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

-- | G2a's hash lines for `forkRows`.
forkHashes ∷ Array String
forkHashes = linesOf (map _.id forkRows)
  [ "d45e4614337e46d540263c7840f338c29cdc69605249190e3dfd54a4b73e4c93"
  , "9fffe9e061437d76219d9378fd29b51001e3a19fcbbfc69ed098cd7c8421059e"
  , "654b0db495eeed00782fbfa7f62df59796ba86d9e351c7e5cd8e7fbefb666f91"
  , "0d6e041862b4f115115ede4157307bdd865f55371d1fc6e7dcd94541f43ac0f5"
  , "75f60af6921b283af77c714e351fc383c0ecb6a3cf8a783be79e222757756698"
  ]
  [ "94dc2f9b0db0c892605be5ea6845a287584b2db3eb2a60997986cbb63d4b94c7"
  , "5ed4fc7af4d82d2521c0108e471f66415a50890c4f274ac7a8823b9e3b68a714"
  , "c405fc3945c647630daa0b6112ba1171ee6658514bfd2b24dd953b9c82f8f7b7"
  , "ad5457889ba5f0c359b17a0be35ce81deddc55b2afc7b0e6ef31c67bea040645"
  , "dd1f9de89ab84ac880a1c8d4d26d5cd03fa6af9e245d359012321aef54fc9695"
  ]

-- | G2a's hash lines of D12 to D14.
corpusHashes ∷ Array String
corpusHashes = linesOf [ "D12", "D13", "D14" ]
  [ "5d86e0d17b04d2c420b26afc11c34eef6b803bddee9d6bfae28f95d1b7fed8f5"
  , "a0d76340e5090fe96b14a17f8074230a94de2462487a17f28864454842a3ccd2"
  , "4a537672b5b12f43aa930a1f51da77f7b6da9dab82230c827805449e34936d8c"
  ]
  [ "d9dcf8266b33607adfd5ccf2ec3c6798816418ec79f8898716b8065856f36c6f"
  , "9885e5c5958f14ac1b96f422a6429c056cdfaa9f160f6ff7e89f4d5bc9435082"
  , "9858a96337848c3af80b46a894371fc1d201ce731be63c8ba1984560b5954cc5"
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
