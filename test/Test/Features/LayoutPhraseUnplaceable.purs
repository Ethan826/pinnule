-- | A phrase whose first adverb no offset can hang (review round 4, F1).
-- | All words advance 10 units, ascent 1 and descent 0, with both line
-- | widths 150 and both gaps 76. The synthetic divider lengths are
-- | fixed so varying the tall letter isolates the adverb's start.
-- |
-- | "In" runs past the junction to the leg of "also". Moving "only"
-- | across the slant extends its connector but does not change the
-- | normal gap of 76 or the word's position down its own slant.
-- | Its possible starts project to 133 and 198, successive points
-- | with 56x - 33y = 65 × 76. At a tall letter of 165 the nearest
-- | point is 133, leaving 58 past the connector's half-width of 75
-- | for a clearance of 102. At 166, the nearest is 198, leaving 123.
-- | The first case refuses the phrase by name and prints the reason
-- | for its alternative. The second draws without a clearance fault.
module Test.Features.LayoutPhraseUnplaceable
  ( layoutPhraseUnplaceableSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), hush)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Traversable (traverse)
import Data.Variant (Variant, inj)
import Domain.FontInstance (defaultInstance)
import Domain.Geometry (fromInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (MeasureErrors, TextMetrics, mkLength, noLength)
import Features.Layout (layout)
import Features.Layout.Failure (PlacementErrors)
import Features.Layout.Settings (MarkLength(..))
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
          map laidOutIn (styledWith 165) `shouldEqual` Right [ Left unhung ]
    it "gives the refusal as the renderer's line for its alternative"
      $ deferred \_ →
          map renderedWith (styledWith 165) `shouldEqual` Right (Left [ line ])
    it "draws it with tall letter 166, leaving 123 after the connector"
      $ deferred \_ → do
          map (faultsIn 166) (styledWith 166) `shouldEqual` Right (Just [])
  where
  unhung = inj (Proxy ∷ Proxy "unplaceable")
    { phrase: "in pond", adverb: "only" }
  line = "alternatives[0]: no offset hangs \"only\" clear of the lines "
    <> "of the phrase \"in pond\""

-- | The reviewer's settings, with explicit divider lengths.
settingsWith ∷ Unit → Settings
settingsWith _ = reference
  { textGap = fromInt 76
  , hangGap = fromInt 76
  , subjectDividerRise = divider
  , subjectDividerDrop = divider
  , objectDividerRise = divider
  , complementDividerRise = divider
  , lines = reference.lines
      { secondary = reference.lines.secondary { width = fromInt 150 } }
  }
  where
  reference = settingsAt (fromInt 1600)
  divider = FixedLength (fromInt 1325)

-- | The style, and the sentence decoded and validated, or why not.
styledWith ∷ Int → Either String Styled
styledWith tall = do
  style ← lmap show (mkStyle (metricsOf tall) (settingsWith unit) ∷ Refused)
  decoded ← lmap show (decodedAnalysis (encodedAnalysis onlyAlsoIn))
  valid ← lmap show (validated decoded)
  pure { style, valid }

type Refused = Either (Variant (StyleErrors ())) Style

-- | A style and a valid analysis to draw with it.
type Styled = { style ∷ Style, valid ∷ ValidAnalysis }

-- | Each alternative laid out.
laidOutIn ∷ Styled → Array (Either LayoutErrors Drawing)
laidOutIn styled = map (layout styled.style)
  (NonEmptyArray.toArray (diagrams styled.valid))

-- | The clearance faults of every alternative, if each is drawn.
faultsIn ∷ Int → Styled → Maybe (Array String)
faultsIn tall styled =
  Array.concatMap faults <$> traverse hush (laidOutIn styled)
  where
  faults = clearanceFaults (metricsOf tall) (fromInt 76)

metricsOf ∷ Int → TextMetrics
metricsOf tall = (oneLongWord 1 "" 10)
  { tallLetter = fromMaybe noLength (mkLength (fromInt tall)) }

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
    , settings: settingsWith unit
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
