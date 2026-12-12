-- | Drawings P3-T02c's sixth correction keeps, by their SHA-256 hashes in
-- | both metrics, drawn as `Test.CorpusHashes` draws its rows:
-- |
-- | - fork conjuncts holding an object or phrase relative clause, or a
-- |   subject one, and no relative adverb, as P3-T02b drew them (Codex
-- |   re-gate mxkqa5kd-9stqx5, F1): the line a conjunct holds for its
-- |   pending clauses moved "bells" and "drums" right in the first, by
-- |   20.72 in EB Garamond, though nothing of the clause came near the
-- |   line the fork draws. The hashes are the base's (3a22484), taken
-- |   from this tree with `Features.Layout.HeldLine` restored to the
-- |   base's line, and agree with the base's "bells" at x=204.95;
-- | - D12 to D14 as the owner approved them (correction 5's tree).
-- |
-- | The drawings go to `.build/kept/<metric>/<ID>.svg`.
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

-- | The base's hash lines for `forkRows`.
forkHashes ∷ Array String
forkHashes = linesOf (map _.id forkRows)
  [ "09f5d488b20741d65c8607358c0d198d7aac92d181383c18a77f84566709a32c"
  , "a81f6f54a471e43b7d374feeebf762126b58161ae32ec32245a91d315b143514"
  , "b91a174e08ef9931c24d9d2bb3afd14474bc00ba4bbbcdb3dcf89b4ffad27067"
  , "42477cb24b3ef1e7473a5799cb687bdde0d268652567589ce9f2ffcf5266b5b6"
  , "3406ebf32937406d1d018701919a87018f16a3683aa707bc1675818f34f9d80c"
  ]
  [ "2e2b6a5d9e44d3247fed6b8d926483907c5593d994b81349e2dc24be01143ed3"
  , "6ebbe6623dabad6d4ce3c6c7220c110a0a2f5a8001dbf6ee4b6e9c4c1b824592"
  , "f360849cd0c557beed4f91ea4584035cf167f72b1c72e461cb0fc2abcef12579"
  , "3dac3757926b39bc7dfbc25e60b87c77bc006ec1bcbc7d020b93f0df92a6764c"
  , "3c0f1c7f732ab7a8386d7071f5620d0d01ea3cc903834761d5116850498f075f"
  ]

-- | The approved hash lines of D12 to D14.
corpusHashes ∷ Array String
corpusHashes = linesOf [ "D12", "D13", "D14" ]
  [ "e912c2902d30e3018eb92c2935d4b753d71a00a8cbd7f555ea3932c2d4bb56e3"
  , "1827e54d91b9746a3976c53e2bad2a09ddc4b6ecdc4bc9b0310cbf1c6d0a6c44"
  , "5d755374faa4b621bdc37072998a6bfa8b21d3a9b36940c812b40b209733a111"
  ]
  [ "3d0fcbb3b0aa0734b2de8b524aa91a333812eef3f099053ad7c7748530ecf9d0"
  , "a09d852a61cc9322589c14e5a23a6dd6580df7d6866e0c1c1c3a42b1bb8085dc"
  , "155db7e76e316a26e74b6f1a96bd6f022b35e89cae3db2161f2f4af072ed14d9"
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
