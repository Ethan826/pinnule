-- | The CoNLL-U decoder's reading of a sentence (P2-T06 ruling 1): the
-- | fields it reads, `SpaceAfter=No`, range rows and empty nodes, and the
-- | fields it keeps opaque, a range row's among them (review F11); and a
-- | long chain of heads into a cycle, each word named (review F10). The
-- | fixtures under test/fixtures/conllu hold its other failures.
module Test.Format.Conllu (conlluSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.Either (Either(..), either)
import Data.String (Pattern(..), contains, joinWith)
import Data.Variant (Variant, match)
import Effect.Aff (Aff)
import Domain.Dependencies
  ( Dependencies
  , EmptyNode
  , SyntacticWord
  , mkEmptyPosition
  , mkHead
  , mkWordId
  )
import Format.Conllu (ConlluErrors, fieldName)
import Format.Conllu.Tree (Headed, treeSteps)
import Test.Conllu.Verdict (decoded)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual, shouldSatisfy)

conlluSpec ∷ Spec Unit
conlluSpec = describe "Format.Conllu, decoding" do
  it "reads each row's fields, its space after, and the text" $ deferred \_ →
    Just (decoded possessive) `shouldEqual` map Right possessiveDecoded
  it "ends the sentence at the end of input, with no blank line" $ deferred
    \_ →
      Just (decoded (joinWith "\n" possessiveLines)) `shouldEqual`
        map Right possessiveDecoded
  it "keeps an empty node's place, form and other fields as written"
    $ deferred \_ →
        Just (decoded withEmptyNode) `shouldEqual`
          map Right (withEmpty <$> possessiveDecoded <*> sang)
  it "names each word of a long chain into a cycle in one pass" $ deferred
    \_ →
      lineProblems (decoded (cycleFed unit)) `shouldEqual`
        cycleFedFailures unit
  it "follows at most two heads or dependents a word to find them" $ deferred
    \_ → stepsWithin (cycleFedWords unit)
  where
  withEmpty sentence node = sentence { emptyNodes = [ node ] }

-- | How many words lead into the cycle (review F10): enough that walking
-- | each one's heads again, word by word, follows some 400 million.
fedLength ∷ Int
fedLength = 20000

-- | The line of the chain's last word: the text, the root and the cycle
-- | come first.
lastFedLine ∷ Int
lastFedLine = fedLength + 4

-- | "w w w …": the first word the root; the second and third each the
-- | other's head, a cycle the root does not reach; and `fedLength` words
-- | in a chain leading into the third, each the head of the next.
cycleFed ∷ Unit → String
cycleFed _ = joinWith "\n"
  ([ "# text = " <> joinWith " " forms ] <> Array.mapWithIndex row heads)
  where
  heads = cycleFedHeads unit
  forms = map (const "w") heads
  row index head = joinWith "\t"
    [ show (index + 1), "w", "_", "X", "_", "_", show head, "dep", "_", "_" ]

-- | The HEAD of each word of `cycleFed`, in order.
cycleFedHeads ∷ Unit → Array Int
cycleFedHeads _ = [ 0, 3, 2 ] <> map (_ + 2) (Array.range 1 fedLength)

-- | The words of `cycleFed` as the tree check takes them: each one's
-- | line, ID and HEAD.
cycleFedWords ∷ Unit → Array Headed
cycleFedWords _ =
  Array.catMaybes (Array.mapWithIndex headed (cycleFedHeads unit))
  where
  headed index number = ado
    id ← mkWordId (index + 1)
    head ← mkHead number
    in { line: index + 2, id, head }

-- | The tree check on the words follows at most `stepsPerWord` heads or
-- | dependents a word, and there are as many words as `cycleFed` has.
stepsWithin ∷ Array Headed → Aff Unit
stepsWithin words = do
  Array.length words `shouldEqual` (fedLength + 3)
  treeSteps words `shouldSatisfy` (_ <= stepsPerWord * Array.length words)

-- | How many heads or dependents the tree check may follow for each word:
-- | the root's search follows each dependent once, and the words it
-- | misses are peeled by their heads once each.
stepsPerWord ∷ Int
stepsPerWord = 2

-- | The failures of `cycleFed`: the cycle's two words, on lines 3 and 4,
-- | then each word of the chain, unreachable, on its own line.
cycleFedFailures ∷ Unit → Array String
cycleFedFailures _ = map cycleAt [ 3, 4 ]
  <> map unreachableAt (Array.range 5 lastFedLine)
  where
  cycleAt line = show line <> " HEAD cycle"
  unreachableAt line = show line <> " HEAD unreachable"

-- | Each failure's line and field, and whether it names a cycle.
lineProblems
  ∷ Either (Variant (ConlluErrors ())) Dependencies → Array String
lineProblems outcome = either failures (const []) outcome
  where
  failures = match
    { undecodableConllu: map lineProblem <<< NonEmptyArray.toArray }
  lineProblem failure = show failure.line <> " " <> fieldName failure.field
    <> problemKind failure.problem

-- | " cycle" for a problem that names a cycle, else " unreachable".
problemKind ∷ String → String
problemKind problem
  | contains (Pattern "cycle") problem = " cycle"
  | otherwise = " unreachable"

possessiveLines ∷ Array String
possessiveLines =
  [ "# sent_id = 7"
  , "# text = Marie's cat sang."
  , "1-2\tMarie's\tMarie's\t_\tX\tTypo=Yes\t_\t_\t_\tstart_char=0"
  , "1\tMarie\tMarie\tPROPN\tNNP\tNumber=Sing\t3\tnmod:poss\t_\t_"
  , "2\t's\t's\tPART\tPOS\t_\t1\tcase\t_\t_"
  , "3\tcat\tcat\tNOUN\tNN\t_\t4\tnsubj\t3:nsubj\t_"
  , "4\tsang\tsing\tVERB\tVBD\t_\t0\troot\t0:root\tSpaceAfter=No|Gloss=x"
  , "5\t.\t.\tPUNCT\t.\t_\t4\tpunct\t_\t_"
  ]

possessive ∷ String
possessive = joinWith "\n" possessiveLines <> "\n"

withEmptyNode ∷ String
withEmptyNode = joinWith "\n"
  ( Array.take 6 possessiveLines <> [ emptyLine ] <> Array.drop 6
      possessiveLines
  )
  where
  emptyLine = "3.1\tsang\tsing\tVERB\tVBD\tTense=Past\t_\t_\t2:conj\tGloss=sing"

-- | The empty node of `withEmptyNode`, every field as written.
sang ∷ Maybe EmptyNode
sang = map nodeAt (mkEmptyPosition 3 1)
  where
  nodeAt position =
    { position
    , form: "sang"
    , upos: "VERB"
    , basic: { head: "_", relation: "_" }
    , opaque:
        { lemma: "sing"
        , xpos: "VBD"
        , feats: "Tense=Past"
        , deps: "2:conj"
        , misc: "Gloss=sing"
        }
    }

possessiveDecoded ∷ Maybe Dependencies
possessiveDecoded = ado
  marie ← word 1 "Marie" "PROPN" 3 "nmod:poss" false
    { lemma: "Marie", xpos: "NNP", feats: "Number=Sing", deps: "_" }
    "_"
  marker ← word 2 "'s" "PART" 1 "case" false
    { lemma: "'s", xpos: "POS", feats: "_", deps: "_" }
    "_"
  cat ← word 3 "cat" "NOUN" 4 "nsubj" false
    { lemma: "cat", xpos: "NN", feats: "_", deps: "3:nsubj" }
    "_"
  sung ← word 4 "sang" "VERB" 0 "root" true
    { lemma: "sing", xpos: "VBD", feats: "_", deps: "0:root" }
    "SpaceAfter=No|Gloss=x"
  period ← word 5 "." "PUNCT" 4 "punct" false
    { lemma: ".", xpos: ".", feats: "_", deps: "_" }
    "_"
  first ← mkWordId 1
  last ← mkWordId 2
  in
    { text: "Marie's cat sang."
    , words: [ marie, marker, cat, sung, period ]
    , multiwordTokens:
        [ { first
          , last
          , form: "Marie's"
          , upos: "_"
          , basic: { head: "_", relation: "_" }
          , spaceAfter: true
          , opaque:
              { lemma: "Marie's"
              , xpos: "X"
              , feats: "Typo=Yes"
              , deps: "_"
              , misc: "start_char=0"
              }
          }
        ]
    , emptyNodes: []
    }

-- | The word row numbered so, with the HEAD numbered so, if both are.
word
  ∷ Int
  → String
  → String
  → Int
  → String
  → Boolean
  → { lemma ∷ String, xpos ∷ String, feats ∷ String, deps ∷ String }
  → String
  → Maybe SyntacticWord
word number form upos headNumber relation noSpace fields misc = ado
  id ← mkWordId number
  head ← mkHead headNumber
  in
    { id
    , form
    , upos
    , head
    , relation
    , spaceAfter: not noSpace
    , opaque:
        { lemma: fields.lemma
        , xpos: fields.xpos
        , feats: fields.feats
        , deps: fields.deps
        , misc
        }
    }
