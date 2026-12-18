-- | At T=165, 0.3 T rounds to 66 units (a tie upward). The upright's
-- | half width is 75, so it crosses the object's line at its corner
-- | whatever the depth. At T=1120 the offset is 330 and the figure draws.
-- | Both fixtures keep the review's metric, stroke and gap settings.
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
import Domain.Geometry (Units, fromInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (MeasureErrors, TextMetrics, mkLength, noLength)
import Features.Layout (layout)
import Features.Layout.AdverbDepth (searchDepth)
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
import Program.Render (checkedAnalysis, documentsFor)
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
    it "draws it with the reference tall letter"
      $ deferred \_ → do
          map (faultsIn 1120) (styledWith 1120) `shouldEqual` Right (Just [])
    it "includes the last permitted lattice step"
      $ deferred \_ → searchDepth "refused" (fromInt 5) [] (clearFrom 5)
          `shouldEqual` Right (fromInt 5)
    it "refuses when the first clear step is beyond the inclusive bound"
      $ deferred \_ → searchDepth "refused" (fromInt 5) [] (clearFrom 6)
          `shouldEqual` Left "refused"
    it "takes the least clear step outside a shelf's forbidden interval"
      $ deferred \_ →
          searchDepth "refused" (fromInt 5)
            [ { after: fromInt 1, before: fromInt 3 } ]
            (clearFrom 2)
            `shouldEqual` Right (fromInt 3)
    it "accepts multiple adverbs of the preposition alone"
      $ deferred \_ →
          map (const true)
            (checkedAnalysis (encodedAnalysis (twoAdverbs false)))
            `shouldEqual` Right true
    it "refuses two whole-phrase adverbs in a later alternative"
      $ deferred \_ →
          checkedAnalysis (encodedAnalysis (twoAdverbs true)) `shouldEqual` Left
            [ "alternatives[1].predicate.verb.modifiers[0].phrase: "
                <> "the print draws one adverb of a whole phrase and no more"
            ]
  where
  unhung = inj (Proxy ∷ Proxy "unplaceable")
    { phrase: "in pond", adverb: "only" }
  line = "alternatives[0]: no offset hangs \"only\" clear of the lines "
    <> "of the phrase \"in pond\""

clearFrom ∷ Int → Units → Either String (Maybe Units)
clearFrom minimum step = Right
  (if step >= fromInt minimum then Just step else Nothing)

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
  decoded ← lmap show (decodedAnalysis (encodedAnalysis onlyIn))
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

-- | "Birds fly only in pond.": "only" modifies the whole
-- | phrase "in pond" on the verb.
onlyIn ∷ Analysis
onlyIn = analysisOf "Birds fly only in pond." [] clause
  where
  clause = clauseOf (phrase "Birds" []) (verb "fly" []) Nothing [ inPond ]
  inPond = onVerb (prepPhraseWith words (phrase "pond" []))
  words =
    { preposition: "in"
    , ofPreposition: []
    , ofPhrase: [ adverbPhrase "only" [] ]
    }

twoAdverbs ∷ Boolean → Analysis
twoAdverbs later = analysisOf "Birds fly only also in pond." alternatives
  (clause false)
  where
  alternatives = if later then [ clause true ] else []
  clause whole = clauseOf (phrase "Birds" []) (verb "fly" []) Nothing
    [ onVerb (prepPhraseWith (words whole) (phrase "pond" [])) ]
  words whole =
    { preposition: "in"
    , ofPreposition: if whole then [] else adverbs
    , ofPhrase: if whole then adverbs else []
    }
  adverbs = [ adverbPhrase "only" [], adverbPhrase "also" [] ]
