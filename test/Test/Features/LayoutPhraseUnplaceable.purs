-- | A phrase whose first adverb no offset can hang (review round 4, F1).
-- | The style is the reviewer's: the reference settings at 1600 with
-- | text and hang gaps of 76 and a light stroke of 150, and a metric
-- | with ascent 1, descent 0 and an advance of 10 for every word.
-- | "Birds fly only also in pond.", written as JSON v2, decodes and
-- | validates.
-- |
-- | "in" runs on past the junction to the leg of "also", so the search
-- | for "only" starts at m = 52: 10 m ≥ 2 (80 + 1 + 100 + 2) + 150. The
-- | connector meets "only"'s slant at right angles at its top, and the
-- | word starts (5 × 76 + 3 × (80 + 1)) / 20 = 32 steps, 160, down that
-- | slant, so it lies 160 - 75 = 85 beyond the connector's stroke along
-- | the slant at every m, short of the 102 it needs; from m = 52 on the
-- | connector reaches across the word, and along x and y the word comes
-- | no further from it. Layout refuses the phrase, naming it and the
-- | adverb, where the search once ran on without end, and the command
-- | line's renderer gives the refusal as its line.
-- |
-- | With a hang gap of 92 the word starts 36 steps, 180, down, 105 beyond
-- | the connector, and the phrase is drawn with no clearance fault; with
-- | 91 it starts 35 steps down, 175, 100 beyond, and is refused.
module Test.Features.LayoutPhraseUnplaceable
  ( layoutPhraseUnplaceableSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), hush)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Data.Variant (Variant, inj)
import Domain.FontInstance (defaultInstance)
import Domain.Geometry (fromInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (MeasureErrors)
import Features.Layout (layout)
import Features.Layout.Failure (PlacementErrors)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , mkStyle
  , settingsAt
  )
import Features.Notation (diagrams)
import Features.Validate (ValidAnalysis)
import Program.Render (documentsFor)
import Test.AnalysisEncoding (encodedAnalysis)
import Test.Analyses
  ( adverbPhrase
  , analysisOf
  , clauseOf
  , phrase
  , validated
  , verb
  )
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaults)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.Metrics (oneLongWord)
import Test.PhraseAnalyses (onVerb, prepPhraseWith)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type LayoutErrors = Variant (MeasureErrors (PlacementErrors ()))

layoutPhraseUnplaceableSpec ∷ Spec Unit
layoutPhraseUnplaceableSpec =
  describe "Features.Layout, a phrase adverb no offset can hang" do
    it "refuses it at its phrase, where the search ran on without end"
      $ deferred \_ →
          map laidOutIn (styledWith 76) `shouldEqual` Right [ Left unhung ]
    it "gives the refusal as the renderer's line for its alternative"
      $ deferred \_ →
          map renderedWith (styledWith 76) `shouldEqual` Right (Left [ line ])
    it "draws it with a hang gap of 92, its word 105 clear, not of 91"
      $ deferred \_ → do
          map faultsIn (styledWith 92) `shouldEqual` Right (Just [])
          map laidOutIn (styledWith 91) `shouldEqual` Right [ Left unhung ]
  where
  unhung = inj (Proxy ∷ Proxy "unplaceable")
    { phrase: "in pond", adverb: "only" }
  line = "alternatives[0]: no offset hangs \"only\" clear of the lines "
    <> "of the phrase \"in pond\""

-- | The reviewer's settings, with the hang gap given.
settingsWith ∷ Int → Settings
settingsWith hangGap = reference
  { textGap = fromInt 76
  , hangGap = fromInt hangGap
  , lines = reference.lines
      { secondary = reference.lines.secondary { width = fromInt 150 } }
  }
  where
  reference = settingsAt (fromInt 1600)

-- | The style, and the sentence decoded and validated, or why not.
styledWith ∷ Int → Either String Styled
styledWith hangGap = do
  style ← lmap show (mkStyle metrics (settingsWith hangGap) ∷ Refused)
  decoded ← lmap show (decodedAnalysis (encodedAnalysis onlyAlsoIn))
  valid ← lmap show (validated decoded)
  pure { style, valid }
  where
  metrics = oneLongWord 1 "" 10

type Refused = Either (Variant (StyleErrors ())) Style

-- | A style and a valid analysis to draw with it.
type Styled = { style ∷ Style, valid ∷ ValidAnalysis }

-- | Each alternative laid out.
laidOutIn ∷ Styled → Array (Either LayoutErrors Drawing)
laidOutIn styled = map (layout styled.style)
  (NonEmptyArray.toArray (diagrams styled.valid))

-- | The clearance faults of every alternative, if each is drawn.
faultsIn ∷ Styled → Maybe (Array String)
faultsIn styled =
  Array.concatMap faults <$> traverse hush (laidOutIn styled)
  where
  faults = clearanceFaults (oneLongWord 1 "" 10) (fromInt 76)

-- | The number of documents the command line's renderer writes, or its
-- | lines.
renderedWith ∷ Styled → Either (Array String) Int
renderedWith styled =
  NonEmptyArray.length <$> documentsFor drawer styled.valid
  where
  drawer =
    { font: "test"
    , family: "Test"
    , style: styled.style
    , settings: settingsWith 76
    , fontInstance: defaultInstance
    , embeddedFont: Nothing
    }

-- | "Birds fly only also in pond.": "only" and "also" modify the whole
-- | phrase "in pond" on the verb.
onlyAlsoIn ∷ Analysis
onlyAlsoIn = analysisOf "Birds fly only also in pond." [] clause
  where
  clause = clauseOf (phrase "Birds" []) (verb "fly" []) Nothing [ inPond ]
  inPond = onVerb (prepPhraseWith words (phrase "pond" []))
  words =
    { preposition: "in"
    , ofPreposition: []
    , ofPhrase: [ adverbPhrase "only" [], adverbPhrase "also" [] ]
    }
