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
-- | The hashes pin the marks approved for G2b. The drawings go to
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
    "keeps G2b's object, phrase and subject relatives on fork conjuncts"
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

-- | G2b's hash lines for `forkRows`.
forkHashes ∷ Array String
forkHashes = linesOf (map _.id forkRows)
  [ "4334a2cdec4db76e94a0673e97fcf6ec97104d4523083430843c205bf85b150b"
  , "698559c535eb2ae58dafe893e83b82b353ae880e368334be294172f72d40f011"
  , "479a38939d8b9b4c63e1d5fe35c52b3404272e181949cd1591aa556fa4e3aed9"
  , "d5ba9983ae8b48c18d28f55a2a286cbc1554395c2e9754500397677f4f8f407c"
  , "0857506920b9c19604cd84ffefca63865a5c812cef08c6b1f1e2d989e9b9ad5b"
  ]
  [ "a2e7feaad51cce1e9c0efec677d7b82f532d26637eca3f37d124232fefc4fc1a"
  , "6b829a60a3225502e336abbdd1e07b8a63052d9732ead1ea3d0ecd7bf67b4dba"
  , "4a4ee39d33f419649e8946e75e0c9056958a24af61fa376fea1735a3fffb81b9"
  , "90633af280d7ea4cb3243e00f3df5e79c8cfabd218850b57d2588f58bbf0626f"
  , "a989321db01f24dbf4b6d8035ec5b9ef03bb2e79b5f0beaf03fdbeba551a5893"
  ]

-- | G2b's hash lines of D12 to D14.
corpusHashes ∷ Array String
corpusHashes = linesOf [ "D12", "D13", "D14" ]
  [ "f25df2ec8bebceb0c1fc99a1c9cb8542f0d2f4ef832de898b4ba2d5df9780af8"
  , "740a0ba8564e94d6301006791830b7e51a699010f3d534b961074ae1eefcfc05"
  , "0963d4f6d0e565c571aa4bbcb4312c1b43590e8bf7b985c578809ed67230e97f"
  ]
  [ "09ba11f0cbd7c7a5c98ce8d267eae0f861fed4b550fb644a19a016859cc20ea8"
  , "1f31e7af1a27d919323c352bd51afe778eac6006d51e3e757b52ce24a0e19ba4"
  , "a8ab4ed24ccc4593f6b702a87338fe8d4c5980812789de565a2932760925da9a"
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
