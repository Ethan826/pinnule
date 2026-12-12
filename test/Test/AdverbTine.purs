-- | "where" on a clause whose subject is compound (P3-T02c ruling 5;
-- | correction 1, F3), in both metrics: one unit left of the foot, the
-- | strip of the slant and its continuation meets no part of the compound
-- | subject, its upper tine, line and words included, only the subject
-- | divider (with the fixed metric) or nothing, the slant's word then
-- | binding the foot (in EB Garamond). The tine runs along (3, 4), so in
-- | sheared coordinates it stands upright at the u of the fork's apex,
-- | every shape of the upper conjunct at or left of it; the divider stands
-- | right of the apex and its top, 7/8 em above the line, lies further
-- | right in u still. So the divider, or the word, binds the foot before
-- | the tine can: the case the task's ruling 5 describes, the tine moving
-- | the foot right, has no input, and these four, the upper conjunct long,
-- | with a slant, with a phrase, and the lower with a phrase, show it.
module Test.AdverbTine (adverbTineSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, either)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram (Role(..))
import Domain.Grammar (Analysis)
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..), Joiner(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( NounModifier(..)
  , NounPhrase
  , mkNominal
  , plainAdjective
  )
import Domain.Grammar.VerbModifier as VerbModifier
import Domain.Primitive (Drawing, Primitive(..), Segment, strokeWidth)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, strokeFor)
import Test.Deferred (deferred)
import Test.DrawingShapes (labelOf, segmentsOf)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (checkedStyle, drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , nounPhrase
  , nounPhraseOn
  , partOf
  , refusedByMistake
  , single
  )
import Test.RelativeConnectors (connectorsOf)
import Test.RelativeDrawn (Clearing, movedLeft, rayClears, x, y)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | What the strip one unit left of the foot meets, by kind.
data Met = Divider | Tine | Word String | Other String

derive instance Eq Met

instance Show Met where
  show met = case met of
    Divider → "Divider"
    Tine → "Tine"
    Word word → shownWith "Word" word
    Other what → shownWith "Other" what

-- | How `show` writes a constructor applied to a string.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> show argument
  <> ")"

adverbTineSpec ∷ Spec Unit
adverbTineSpec =
  describe "Features.Layout, \"where\" past a compound subject" do
    it "lets the divider, not the upper tine, bind the foot: fixed metric"
      $ deferred \_ → either fail
          ( \style →
              metOf referenceMetrics (clearingOf style)
                (drawn fixtureSettings)
                `shouldEqual` map (const [ Divider ]) cases
          )
          (checkedStyle fixtureSettings)
    it "lets the word, not the upper tine, bind the foot: EB Garamond"
      $ deferred \_ →
          withGaramond (garamondSettings unit) \metrics style →
            metOf metrics (clearingOf style) (drawnAll style)
              `shouldEqual` map (const []) cases

-- | What the strip meets one unit left of the foot, for each case.
metOf
  ∷ TextMetrics
  → Clearing
  → (Analysis → Either String (Array Drawing))
  → Array (Array Met)
metOf metrics clearing draw = map metIn cases
  where
  metIn analysis = either (pure <<< Other)
    (Array.concatMap (meetsOf metrics clearing))
    (draw analysis)

-- | The upper conjunct long; with a slant; with a phrase; and the lower
-- | conjunct with a phrase.
cases ∷ Array Analysis
cases =
  [ whereOf "husbandmen and sons" (bare "husbandmen") (bare "sons")
  , whereOf "weary husbandmen and sons"
      (nounPhrase (Noun "husbandmen") [ Adjective (plainAdjective "weary") ])
      (bare "sons")
  , whereOf "husbandmen of Kentuckyville and sons"
      (nounPhrase (Noun "husbandmen") [ ofKentuckyville ])
      (bare "sons")
  , whereOf "men and sons of Kentuckyville" (bare "men")
      (nounPhrase (Noun "sons") [ ofKentuckyville ])
  ]
  where
  bare noun = nounPhrase (Noun noun) []
  ofKentuckyville = nounPhraseOn "of" (single (Noun "Kentuckyville") [])

-- | "Fields are places where S rest.", S the two conjuncts given.
whereOf ∷ String → NounPhrase → NounPhrase → Analysis
whereOf subject first second =
  analysisOf ("Fields are places where " <> subject <> " rest.")
    ( clauseOf (single (Noun "Fields") [])
        (partOf [ "are" ] [] Nothing (Just places))
    )
  where
  places = Subjective
    (Single (NounAttribute (nounPhrase (Noun "places") [ clauseOn rest ])))
  rest = clauseOf both
    (partOf [ "rest" ] [ VerbModifier.RelativeAdverb "where" ] Nothing Nothing)
  both = either (refusedByMistake "a nominal") identity
    ( mkNominal
        { conjuncts: Coordinated
            { first
            , rest: NonEmptyArray.singleton
                { joiner: Conjunction "and", item: second }
            , correlative: Nothing
            }
        , shared: []
        }
    )

-- | The strip's clearing: as wide as the wider of the connector and the
-- | slant, an em / 16 each side.
clearingOf ∷ Style → Clearing
clearingOf style =
  { width: max (connectorWidth style) (strokeWidth (strokeFor style Secondary))
  , margin: sixteenthOfEm (settingsOf style)
  }

-- | Each primitive but the connector, the slant and its word that the
-- | strip from the foot moved a unit left meets, up to the anchor's line.
meetsOf ∷ TextMetrics → Clearing → Drawing → Array Met
meetsOf metrics clearing drawing = case connectorsOf drawing of
  [ connector ] → metFrom connector
  found → connectorCount found
  where
  segments = Array.concatMap segmentsOf drawing.primitives
  metFrom connector = maybe [ Other "no slant" ] (metAlong connector)
    (Array.find (leaving connector) segments)
  leaving connector segment = segment.from == connector.to
    && segment /= connector
  metAlong connector slant = map (kindOf slant)
    ( Array.filter (meets connector slant)
        (Array.filter (notOwn connector slant) drawing.primitives)
    )
  meets connector slant primitive = not
    ( rayClears metrics clearing (drawing { primitives = [ primitive ] })
        { anchor: connector.from, port: movedLeft 1 slant.to }
    )
  notOwn connector slant primitive =
    Array.null (Array.intersect [ connector, slant ] (segmentsOf primitive))
      && map _.text (labelOf primitive) /= Just "where"

-- | How many connectors were drawn, where one should be.
connectorCount ∷ Array Segment → Array Met
connectorCount found = [ Other (show (Array.length found) <> " connectors") ]

-- | A vertical stroke crossing the slant's line is a divider; a corner
-- | above the line, a fork's tine; a label, its word.
kindOf ∷ Segment → Primitive → Met
kindOf slant primitive = case primitive of
  SegmentPrimitive segment
    | x segment.from == x segment.to && crosses segment → Divider
  CornerPrimitive corner
    | y corner.corner < y slant.to → Tine
  LabelPrimitive label → Word label.text
  _ → Other (show primitive)
  where
  crosses segment = min (y segment.from) (y segment.to) < y slant.to
    && y slant.to < max (y segment.from) (y segment.to)
