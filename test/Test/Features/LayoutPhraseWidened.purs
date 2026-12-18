-- | A phrase whose object's slot is widened by its modifiers, and
-- | its short-slot counterpart. Both are decoded through JSON v2.
-- |
-- | The bare pond uses a light center gap of 363, a tall letter of
-- | 1120 and advance 10,000 for "alongside". At the nearest exact-gap
-- | point (1320,1525) the word starts q = 1984 down the slant. Ruling 6
-- | requires q ≥ 1984 + 10,000 + 1456 + 38 × 65 / 56, so the first
-- | legal junction is at step 208, or (6864,11648).
-- |
-- | The wider pond uses a tall letter of 350 and ascent 800. The start
-- | (726,517) projects to 52910 / 65 = 814. The advance and the gap to
-- | the upper edge require another 10000 + 455 + 38 × 65 / 56 units.
-- | The first junction that carries this is step 175. The modifier
-- | spacing is ceil((130 × 1163 + 65 × 75)/112) = 1394. In the band
-- | ending at y = 10000 the tail's right edge is at 162 and the first
-- | slant's initial left edge at -32. The gap of 100 moves the first
-- | attachment to 295. Centering takes 2 × 295 + 1394 = 1984 units.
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
import Test.Metrics (advanceIn, noDescenders)
import Test.Overlap (Polygon, miterJoin, strokeRectangle)
import Test.PhraseAnalyses (birdsAlongsideBarePond, birdsAlongsidePond)
import Test.PhraseChecks
  ( angleAllowanceOf
  , carriesPreposition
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
      case drawingsOf wideMetrics birdsAlongsidePond of
        Right [ drawing ] → do
          clearanceFaults wideMetrics (wideGap unit).textGap drawing
            `shouldEqual` []
          horizontalClear wideMetrics drawing `shouldEqual` pure [ true, true ]
          junctionMargins wideMetrics drawing [ 0, -1 ] `shouldEqual` pure
            [ true, true ]
          carriesAt wideMetrics drawing [ 0, -1 ] `shouldEqual` pure
            [ true, false ]
        outcome → fail (show outcome)
    it "turns a short slot's slant only past the whole of alongside"
      $ deferred \_ →
          case drawingsOf narrowMetrics birdsAlongsideBarePond of
            Right [ drawing ] → do
              clearanceFaults narrowMetrics (wideGap unit).textGap drawing
                `shouldEqual` []
              junctionMargins narrowMetrics drawing [ 0 ] `shouldEqual` pure
                [ true ]
              carriesWord drawing [ 0, -1 ] `shouldEqual` pure [ true, false ]
              map startsAfter (junctionOf drawing)
                `shouldEqual` map _.start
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
  , tallLetter: lengthOf 1120
  , descent: lengthOf 0
  , descenders: noDescenders
  }
  where
  advance text = Right (lengthOf (if text == "alongside" then 10000 else 10))

lengthOf ∷ Int → Length
lengthOf count = fromMaybe noLength (mkLength (fromInt count))

wideMetrics ∷ TextMetrics
wideMetrics = narrowMetrics { ascent = lengthOf 800, tallLetter = lengthOf 350 }

-- | The sentence written as JSON v2, decoded back to itself, validated,
-- | and each alternative drawn, or why it could not be.
drawingsOf ∷ TextMetrics → Analysis → Either String (Array Drawing)
drawingsOf metrics analysis = do
  decoded ← throughFormat analysis
  valid ← lmap show (validated decoded)
  style ← lmap show (mkStyle metrics settings ∷ Either Refusal Style)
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

-- | Whether the horizontal has the worked minimum length of 1984 units,
-- | and whether it lies an em / 16 plus the angle allowance
-- | from the text box of "alongside".
horizontalClear ∷ TextMetrics → Drawing → Maybe (Array Boolean)
horizontalClear metrics drawing = do
  parts ← partsOf metrics drawing
  line ← strokeRectangle parts.horizontal
  pure
    [ xOf parts.horizontal.to - xOf parts.horizontal.from == BigInt.fromInt 1984
    , clearBy parts.margin parts.box line
    ]

-- | Where the horizontal leaves the slant.
junctionOf ∷ Drawing → Maybe Point
junctionOf drawing = _.horizontal.from <$> partsOf narrowMetrics drawing

-- | The worked word offset (1320,1525) less the junction (6864,11648).
startsAfter ∷ Point → Point
startsAfter junction = displace junction offset
  where
  offset = Offset { x: fromInt (-5544), y: fromInt (-10123) }

-- | Whether the slant, with its junction moved each number of steps
-- | along it, runs from its attachment to the end of "alongside"'s word
-- | plus 1456 to the upper edge, which lies 38 × 65 / 56 before the
-- | junction along the slant. Scale the projection by 65 × 56.
carriesWord ∷ Drawing → Array Int → Maybe (Array Boolean)
carriesWord drawing steps = do
  parts ← partsOf narrowMetrics drawing
  preposition ← labelNamed "alongside" drawing
  let
    reach = BigInt.fromInt (65 * (10000 + 1456) * 56 + 38 * 65 * 65)
    carried moved = BigInt.fromInt 56 * alongFrom preposition.start moved
      >= reach
    junctionAt step = displace parts.horizontal.from (stepsAlong step)
  pure (map (carried <<< junctionAt) steps)

carriesAt ∷ TextMetrics → Drawing → Array Int → Maybe (Array Boolean)
carriesAt metrics drawing steps = do
  parts ← partsOf metrics drawing
  label ← labelNamed "alongside" drawing
  advance ← advanceIn metrics label.text
  let
    at step = parts.slant
      { to = displace parts.horizontal.from (stepsAlong step) }
  pure (map (carriesPreposition metrics label advance <<< at) steps)

-- | Sixty-five times the length along the slant from one point to another.
alongFrom ∷ Point → Point → BigInt.BigInt
alongFrom from to = BigInt.fromInt 33 * (xOf to - xOf from)
  + BigInt.fromInt 56 * (yOf to - yOf from)

-- | The preposition's box, its margin, its slant, its horizontal and the
-- | object standing on it, as drawn.
partsOf ∷ TextMetrics → Drawing → Maybe Parts
partsOf metrics drawing = do
  preposition ← labelNamed "alongside" drawing
  slant ← ownSlant textGap drawing preposition
  horizontal ← horizontalOf textGap drawing preposition
  object ← objectOn textGap drawing horizontal
  box ← textPolygon metrics preposition
  let margin = hundred + angleAllowanceOf metrics preposition
  pure { box, margin, slant, horizontal, object }
  where
  textGap = (wideGap unit).textGap
  hundred = BigInt.fromInt 100

-- | Whether every margin holds with the horizontal, its corner, the
-- | object and the slant's end moved each number of steps along the
-- | slant: the box from the horizontal, the corner and the words by its
-- | margin, the slant from the words by an em / 16.
junctionMargins ∷ TextMetrics → Drawing → Array Int → Maybe (Array Boolean)
junctionMargins metrics drawing steps = do
  parts ← partsOf metrics drawing
  traverse (marginsAt metrics parts) steps

marginsAt ∷ TextMetrics → Parts → Int → Maybe Boolean
marginsAt metrics parts steps = ado
  line ← strokeRectangle horizontal
  words ← textPolygon metrics (movedLabel offset parts.object)
  slant ← strokeRectangle (parts.slant { to = displace parts.slant.to offset })
  join ← miterJoin corner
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
