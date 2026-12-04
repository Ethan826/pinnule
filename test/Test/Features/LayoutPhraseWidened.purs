-- | A phrase whose object's slot is widened by its modifiers, and the same
-- | phrase with a short slot (review rounds 2 and 3, F2 and F1). The
-- | settings are the reference settings at 1600 with a text gap of 400
-- | and a word padding of 1; the metric has an ascent of 20, a descent of
-- | 0, and an advance of 10,000 for "alongside" and 10 for every other
-- | word. "alongside" starts 232 steps down its slant, (5 × 675 + 3 ×
-- | (400 + 20)) / 20 rounded up, at the step's point plus 80 × (4, -3),
-- | and its box runs 10,000 on down the slant. Each sentence is written
-- | as JSON v2, decoded, validated and drawn, and no stroke crosses a
-- | text box.
-- |
-- | - "Birds fly alongside the blue pond.": "the" and "blue" lengthen the
-- |   horizontal drawn under the box, which must then lie an em / 16 plus
-- |   the angle allowance, 2, from it, and the junction is the first step
-- |   at which every margin holds as drawn: one step higher one fails.
-- | - "Birds fly alongside pond.": the horizontal, 1 + 10 + 1 = 12 long,
-- |   reaches 12 × 4 / 5 + 22.5 = 32.1 across the slant toward the box,
-- |   which starts 400 across it, and the words, standing 400 above the
-- |   line 1 after the junction, reach 260.8 across: both lie between the
-- |   slant and the box, clear of it at every step. So the junction is
-- |   the first step at which the slant carries the whole of "alongside"
-- |   (review round 4, F3): its length, 5 k, at least the word's start,
-- |   5 × 232, its advance, 10,000, and an em / 16, 100, so k = 2252; one
-- |   step higher the slant turns 5 short of that, under the word (the
-- |   search once put the junction where the word starts, and before that
-- |   at step 2303).
module Test.Features.LayoutPhraseWidened
  ( layoutPhraseWidenedSpec
  , narrowMetrics
  , wideGap
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe, fromMaybe)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Geometry (Offset(..), Point, displace, fromInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing, Label, Segment)
import Domain.TextMetrics (Length, TextMetrics, mkLength, noLength)
import Features.Layout.Style (Settings, Style, StyleErrors, mkStyle, settingsAt)
import Features.Notation (diagrams)
import JS.BigInt as BigInt
import Test.AnalysisEncoding (encodedAnalysis)
import Test.Analyses (validated)
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaults)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.LayoutFixtures (laidOut)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.Metrics (noDescenders)
import Test.Overlap (Polygon, mitreJoin, strokeRectangle)
import Test.PhraseAnalyses (birdsAlongsideBarePond, birdsAlongsidePond)
import Test.PhraseChecks
  ( angleAllowanceOf
  , clearBy
  , horizontalOf
  , movedLabel
  , movedSegment
  , objectOn
  , stepsAlong
  , textPolygon
  , xOf
  , yOf
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | What the margins at a junction are taken from, as drawn.
type Parts =
  { box ∷ Polygon
  , margin ∷ BigInt.BigInt
  , slant ∷ Segment
  , horizontal ∷ Segment
  , object ∷ Label
  }

layoutPhraseWidenedSpec ∷ Spec Unit
layoutPhraseWidenedSpec =
  describe "Features.Layout, a phrase whose object's slot is widened" do
    it "keeps the drawn horizontal clear of alongside" $ deferred \_ →
      case drawingsOf birdsAlongsidePond of
        Right [ drawing ] → do
          clearanceFaults narrowMetrics (wideGap unit).textGap drawing
            `shouldEqual` []
          horizontalClear drawing `shouldEqual` pure [ true, true ]
          junctionMargins drawing [ 0, -1 ] `shouldEqual` pure [ true, false ]
        outcome → fail (show outcome)
    it "turns a short slot's slant only past the whole of alongside"
      $ deferred \_ →
          case drawingsOf birdsAlongsideBarePond of
            Right [ drawing ] → do
              clearanceFaults narrowMetrics (wideGap unit).textGap drawing
                `shouldEqual` []
              junctionMargins drawing [ 0 ] `shouldEqual` pure [ true ]
              carriesWord drawing [ 0, -1 ] `shouldEqual` pure [ true, false ]
              map startsAfter (junctionOf drawing)
                `shouldEqual` map (stepsOn 2020 <<< _.start)
                  (labelNamed "alongside" drawing)
            outcome → fail (show outcome)

-- | The reference settings with a text gap of 400 and a word padding of
-- | 1, made when a check asks for them, not while the module loads.
wideGap ∷ Unit → Settings
wideGap _ = (settingsAt (fromInt 1600))
  { textGap = fromInt 400, wordPadding = fromInt 1 }

-- | Ascent 20, descent 0, an advance of 10,000 for "alongside" and of 10
-- | for any other word.
narrowMetrics ∷ TextMetrics
narrowMetrics =
  { advance
  , ascent: lengthOf 20
  , descent: lengthOf 0
  , descenders: noDescenders
  }
  where
  advance text = Right (lengthOf (if text == "alongside" then 10000 else 10))

lengthOf ∷ Int → Length
lengthOf count = fromMaybe noLength (mkLength (fromInt count))

-- | The sentence written as JSON v2, decoded back to itself, validated,
-- | and each alternative drawn, or why it could not be.
drawingsOf ∷ Analysis → Either String (Array Drawing)
drawingsOf analysis = do
  decoded ← throughFormat analysis
  valid ← lmap show (validated decoded)
  style ← lmap show (mkStyle narrowMetrics settings ∷ Either Refusal Style)
  traverse (laidOut style) (NonEmptyArray.toArray (diagrams valid))
  where
  settings = wideGap unit

type Refusal = Variant (StyleErrors ())

throughFormat ∷ Analysis → Either String Analysis
throughFormat analysis = case decodedAnalysis (encodedAnalysis analysis) of
  Right decoded | decoded == analysis → Right decoded
  outcome → Left (changedBy outcome)
  where
  changedBy outcome = "format v2 changed the analysis: " <> show outcome

-- | Whether the horizontal drawn is longer than the object's word and
-- | its padding, and whether it lies an em / 16 plus the angle allowance
-- | from the text box of "alongside".
horizontalClear ∷ Drawing → Maybe (Array Boolean)
horizontalClear drawing = do
  parts ← partsOf drawing
  line ← strokeRectangle parts.horizontal
  pure
    [ xOf parts.horizontal.to - xOf parts.horizontal.from > BigInt.fromInt 12
    , clearBy parts.margin parts.box line
    ]

-- | Where the horizontal leaves the slant.
junctionOf ∷ Drawing → Maybe Point
junctionOf drawing = _.horizontal.from <$> partsOf drawing

-- | Where a word starts on a slant whose step is the junction: 80 × (4,
-- | -3) off it.
startsAfter ∷ Point → Point
startsAfter junction = displace junction offset
  where
  offset = Offset { x: fromInt 320, y: fromInt (-240) }

-- | `steps` steps of (3, 4) on from the point.
stepsOn ∷ Int → Point → Point
stepsOn steps point = displace point offset
  where
  offset = Offset { x: fromInt (3 * steps), y: fromInt (4 * steps) }

-- | Whether the slant, with its junction moved each number of steps
-- | along it, runs from its attachment to the end of "alongside"'s word
-- | along it and an em / 16 beyond, read from the label's start and the
-- | metric's advance, 10,000: five times each length along the slant,
-- | 3 x + 4 y of what it spans, to keep them whole.
carriesWord ∷ Drawing → Array Int → Maybe (Array Boolean)
carriesWord drawing steps = do
  parts ← partsOf drawing
  preposition ← labelNamed "alongside" drawing
  let
    reach = alongFrom parts.slant.from preposition.start
      + BigInt.fromInt (5 * (10000 + 100))
    carried moved = alongFrom parts.slant.from moved >= reach
    junctionAt step = stepsOn step parts.horizontal.from
  pure (map (carried <<< junctionAt) steps)

-- | Five times the length along the slant from one point to another.
alongFrom ∷ Point → Point → BigInt.BigInt
alongFrom from to = BigInt.fromInt 3 * (xOf to - xOf from)
  + BigInt.fromInt 4 * (yOf to - yOf from)

-- | The preposition's box, its margin, its slant, its horizontal and the
-- | object standing on it, as drawn.
partsOf ∷ Drawing → Maybe Parts
partsOf drawing = do
  preposition ← labelNamed "alongside" drawing
  slant ← ownSlant textGap drawing preposition
  horizontal ← horizontalOf textGap drawing preposition
  object ← objectOn textGap drawing horizontal
  box ← textPolygon narrowMetrics preposition
  let margin = hundred + angleAllowanceOf narrowMetrics preposition
  pure { box, margin, slant, horizontal, object }
  where
  textGap = (wideGap unit).textGap
  hundred = BigInt.fromInt 100

-- | Whether every margin holds with the horizontal, its corner, the
-- | object and the slant's end moved each number of steps along the
-- | slant: the box from the horizontal, the corner and the words by its
-- | margin, the slant from the words by an em / 16.
junctionMargins ∷ Drawing → Array Int → Maybe (Array Boolean)
junctionMargins drawing steps = do
  parts ← partsOf drawing
  traverse (marginsAt parts) steps

marginsAt ∷ Parts → Int → Maybe Boolean
marginsAt parts steps = ado
  line ← strokeRectangle horizontal
  words ← textPolygon narrowMetrics (movedLabel offset parts.object)
  slant ← strokeRectangle (parts.slant { to = horizontal.from })
  join ← mitreJoin corner
  in allClear parts { line, join, words, slant }
  where
  offset = stepsAlong steps
  horizontal = movedSegment offset parts.horizontal
  corner =
    { from: parts.slant.from
    , corner: horizontal.from
    , to: horizontal.to
    , stroke: parts.slant.stroke
    }

-- | The box from the line, the corner and the words by its margin, and
-- | the slant from the words by an em / 16.
allClear
  ∷ Parts
  → { line ∷ Polygon, join ∷ Polygon, words ∷ Polygon, slant ∷ Polygon }
  → Boolean
allClear parts shapes = clearBy parts.margin parts.box shapes.line
  && clearBy parts.margin parts.box shapes.join
  && clearBy parts.margin parts.box shapes.words
  && clearBy (BigInt.fromInt 100) shapes.slant shapes.words
