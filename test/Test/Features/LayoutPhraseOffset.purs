-- | How far the first adverb of a whole phrase hangs off the
-- | preposition's slant (owner rulings R1, R2 and R6, review rounds 2 and
-- | 3, F3 and F2): the least m, in steps of (-4, 3), at which its word
-- | clears the shapes drawn by an em / 16 plus its angle allowance. Each
-- | test reads m from the drawing and checks the word against every
-- | stroke and corner drawn but its own slant and connector, the
-- | preposition's slant running on past the junction among them, and
-- | against every other label, as drawn and with "only"'s slant and word
-- | one step nearer and its connector one step shorter; at m - 1 a margin
-- | fails. Each drawing also passes the clearance oracle.
-- |
-- | - One adverb, the fixed metric, a text gap of 400 and a hang gap of
-- |   80 at 1600: "only"'s word starts (5 × 80 + 3 × (400 + 1280)) / 20
-- |   = 272 steps down its slant, so its box's top lies 80 below the
-- |   slant's start, 3 m + 80 below the junction. "in"'s slant ends at
-- |   the junction and nothing runs on beside the word; the horizontal,
-- |   carried past the word by "atmosphere", has its lower edge 37.5
-- |   below the junction: 3 m + 80 - 37.5 ≥ 102, so m = 20, and at 19
-- |   the gap is 99.5.
-- | - Two adverbs at the reference settings with the fixed metric: "in"'s
-- |   slant runs on past the junction to the leg of "also" (R2 b),
-- |   alongside "only"'s word, whose upper edge lies the text gap and the
-- |   ascent, 175 + 1280, off its slant; it must lie 102 beyond the
-- |   stroke's half width, 37.5: 5 m ≥ 1594.5, so m = 319, and at 318 the
-- |   gap is 97.5.
-- | - Two adverbs with the metrics of review round 3, F2: a light stroke
-- |   of 76, text and hang gaps of 76, ascent 22, descent 0, an advance of
-- |   20,000 for "only" and 10 for any other word. "only"'s allowance is
-- |   then 1 + 20,022 × 873 / 10^7 rounded up, 3, so its word must lie 103
-- |   beyond the half width, 38, of the slant running on beside it:
-- |   5 m ≥ 80 + 22 + 38 + 103, so m = 49 (the search once took 48).
-- | - "alongside" (ascent 1, descent 0, 10,000 for it and 10 for other
-- |   words, text gap 400, hang gap 76, word padding 1, light stroke 150):
-- |   the slant carries the whole word before it turns (review round 4,
-- |   F3), and "only"'s word, 400 down its slant, lies 333 along it past
-- |   the horizontal's far corner, 67: m = 0, and no step less to try.
module Test.Features.LayoutPhraseOffset (layoutPhraseOffsetSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Maybe (Maybe)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Diagram (Branch(..), Diagram(..), Divider(..), Part(..), Role(..))
import Domain.Diagram as Diagram
import Domain.Geometry (Offset(..), Point, displace, fromInt)
import Domain.Primitive (Drawing, Label, Primitive(..), Segment)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , mkStyle
  , settingsAt
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingChecks (clearanceFaults)
import Test.LayoutDiagrams (labelsOf, segmentsOf)
import Test.LayoutFixtures (laidOut)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.Metrics (oneLongWord, referenceMetrics)
import Test.Overlap (Polygon, mitreJoin, strokeRectangle)
import Test.PhraseChecks
  ( angleAllowanceOf
  , clearBy
  , cornersOf
  , horizontalOf
  , movedLabel
  , textPolygon
  , xOf
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | What the offset test reads: m, whether the margins hold as drawn and
-- | one step nearer, and the oracle's faults.
type Offsets =
  { steps ∷ BigInt, margins ∷ Array Boolean, faults ∷ Array String }

-- | The shapes the word is checked against, and where "only" hangs.
type Drawn =
  { shapes ∷ Array Polygon
  , junction ∷ Point
  , slant ∷ Segment
  , only ∷ Label
  , metrics ∷ TextMetrics
  }

-- | A fixture: its metric, its settings and its preposition.
type Fixture =
  { metrics ∷ TextMetrics, settings ∷ Settings, preposition ∷ String }

layoutPhraseOffsetSpec ∷ Spec Unit
layoutPhraseOffsetSpec = describe "Features.Layout, a phrase adverb's offset" do
  it "offsets only by the least m its word needs from the shapes drawn" do
    offsetIs fixed lowHang 20 "atmosphere" [ "only" ] [ true, false ]
  it "offsets only across from in's slant where a second adverb runs it on" do
    offsetIs fixed reference 319 "x" [ "only", "also" ] [ true, false ]
  it "keeps only's word its allowance clear of the slant running on" do
    offsetIs continuing narrowGaps 49 "x" [ "only", "also" ] [ true, false ]
  it "hangs only from the junction past a long preposition's whole word" do
    offsetIs alongside heavyLight 0 "x" [ "only" ] [ true ]
  where
  fixed settings = { metrics: referenceMetrics, settings, preposition: "in" }
  longOnly = oneLongWord 22 "only" 20000
  continuing settings = { metrics: longOnly, settings, preposition: "in" }
  longAlongside = oneLongWord 1 "alongside" 10000
  alongside settings =
    { metrics: longAlongside, settings, preposition: "alongside" }

-- | That the fixture's phrase, with the object and adverbs given, is
-- | drawn, m being the steps given, the margins as given at m and, while
-- | m > 0, one step nearer, and the oracle finding no fault.
offsetIs
  ∷ (Settings → Fixture)
  → Settings
  → Int
  → String
  → Array String
  → Array Boolean
  → Aff Unit
offsetIs fixtureFor settings steps object adverbs margins =
  either fail checked (drawnWithMetrics fixture.metrics settings diagram)
  where
  fixture = fixtureFor settings
  diagram = withPhrase fixture.preposition object adverbs
  nearer = Array.take (Array.length margins) [ 0, 1 ]
  expected = { steps: BigInt.fromInt steps, margins, faults: [] }
  checked drawing =
    offsetsOf fixture nearer drawing `shouldEqual` pure expected

-- | The diagram drawn with the metric and the settings, or why it could
-- | not be.
drawnWithMetrics ∷ TextMetrics → Settings → Diagram → Either String Drawing
drawnWithMetrics metrics settings diagram = styled >>= draw
  where
  styled = lmap show (mkStyle metrics settings ∷ Either Refusal Style)
  draw style = laidOut style diagram

type Refusal = Variant (StyleErrors ())

reference ∷ Settings
reference = settingsAt (fromInt 1600)

-- | The reference settings with a text gap of 400 and a hang gap of 80.
lowHang ∷ Settings
lowHang = reference { textGap = fromInt 400, hangGap = fromInt 80 }

-- | A light stroke of 76 and text and hang gaps of 76 (round 3, F2).
narrowGaps ∷ Settings
narrowGaps = reference
  { textGap = fromInt 76
  , hangGap = fromInt 76
  , lines = reference.lines
      { secondary = reference.lines.secondary { width = fromInt 76 } }
  }

-- | A text gap of 400, a hang gap of 76, a word padding of 1 and a light
-- | stroke of 150.
heavyLight ∷ Settings
heavyLight = reference
  { textGap = fromInt 400
  , hangGap = fromInt 76
  , wordPadding = fromInt 1
  , lines = reference.lines
      { secondary = reference.lines.secondary { width = fromInt 150 } }
  }

-- | "entertainment | was", the phrase under the subject, adverbs on it.
withPhrase ∷ String → String → Array String → Diagram
withPhrase preposition object adverbs = ClauseDiagram
  { role: Primary
  , first: Plain (wordSlot "entertainment" [ phrase ])
  , rest: [ { divider: SubjectPredicate Primary, slot: was } ]
  }
  where
  was = Plain (wordSlot "was" [])
  phrase = Phrase
    { role: Secondary
    , preposition
    , dependents: []
    , object: Plain (wordSlot object [])
    , phraseDependents: map plain adverbs
    }
  plain word = Slant { role: Secondary, word, dependents: [] }

wordSlot ∷ String → Array Branch → Diagram.Slot
wordSlot word branches = { words: NonEmptyArray.singleton word, branches }

-- | m, read from the drawing, the margins with "only" each number of
-- | steps nearer, and the oracle's faults.
offsetsOf ∷ Fixture → Array Int → Drawing → Maybe Offsets
offsetsOf fixture nearer drawing = do
  preposition ← labelNamed fixture.preposition drawing
  junction ← _.from <$> horizontalOf gap drawing preposition
  only ← labelNamed "only" drawing
  slant ← ownSlant gap (withoutCorners drawing) only
  shapes ← shapesBeside fixture.metrics drawing junction slant only
  let drawn = { shapes, junction, slant, only, metrics: fixture.metrics }
  margins ← traverse (marginsAt drawn) nearer
  pure
    { steps: (xOf junction - xOf slant.from) / BigInt.fromInt 4
    , margins
    , faults: clearanceFaults fixture.metrics gap drawing
    }
  where
  gap = fixture.settings.textGap

-- | The drawing without its corners, which "only"'s slant may continue.
withoutCorners ∷ Drawing → Drawing
withoutCorners drawing =
  drawing { primitives = Array.filter (not <<< isCorner) drawing.primitives }
  where
  isCorner primitive = case primitive of
    CornerPrimitive _ → true
    _ → false

-- | Every stroke and corner drawn but "only"'s slant and connector, and
-- | the boxes of the labels but "only".
shapesBeside
  ∷ TextMetrics → Drawing → Point → Segment → Label → Maybe (Array Polygon)
shapesBeside metrics drawing junction slant only = ado
  strokes ← traverse strokeRectangle (Array.filter other (segmentsOf drawing))
  boxes ← traverse (textPolygon metrics) labels
  in strokes <> boxes <> Array.mapMaybe mitreJoin (cornersOf drawing)
  where
  other segment = segment /= slant && not (connects segment)
  connects segment = segment.from == junction && segment.to == slant.from
  labels = Array.filter (_ /= only) (labelsOf drawing)

-- | Whether "only"'s word clears every shape, and its connector, by an
-- | em / 16 plus its allowance, with its slant `nearer` steps nearer.
marginsAt ∷ Drawn → Int → Maybe Boolean
marginsAt drawn nearer = ado
  word ← textPolygon drawn.metrics (movedLabel offset drawn.only)
  connector ← traverse strokeRectangle connectors
  in Array.all (clearOf word) (drawn.shapes <> connector)
  where
  offset = Offset { x: fromInt (4 * nearer), y: fromInt (-3 * nearer) }
  top = displace drawn.slant.from offset
  margin = BigInt.fromInt 100 + angleAllowanceOf drawn.metrics drawn.only
  clearOf word shape = clearBy margin shape word
  connectors = Array.filter (_.to >>> (_ /= drawn.junction)) [ shortened ]
  shortened = { from: drawn.junction, to: top, stroke: drawn.slant.stroke }
