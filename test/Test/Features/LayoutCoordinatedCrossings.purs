-- | What coordinated modifiers' dotted lines cross (P2-T04b ruling 2),
-- | with the fixed metric and the fixtures' settings and in EB Garamond:
-- | layout records each dotted line with its own conjuncts' slants
-- | (`Features.Layout.layoutCrossings`, review rounds 2 and 3, F3 and
-- | F4), C12's three as worked by hand; in C12 to C15 each line crosses
-- | nothing but those; and the check (`Test.CoordinationChecks`) reports
-- | a planted stroke, label or diagonal, and a slant recorded with another
-- | coordination's line, laid across one line.
module Test.Features.LayoutCoordinatedCrossings
  ( layoutCoordinatedCrossingsSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either, note)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Domain.Fragment (Crossing)
import Domain.Geometry as Geometry
import Domain.Grammar (Analysis)
import Domain.Primitive
  ( Pattern(..)
  , Primitive(..)
  , Segment
  , Stroke
  , mkStroke
  )
import Effect.Aff (Aff)
import Test.Analyses (adjective, adverb, analysisOf, clauseOf, phrase, verb)
import Test.Compounds (conjunction)
import Test.CoordinatedAnalyses
  ( deliberatelyAndPresumptuously
  , heroOfTheBook
  , mentalMoralMuscular
  , nounsCoordinated
  , sortOfGunpowder
  , verbsCoordinated
  )
import Test.CoordinatedDrawings (firstConjunct)
import Test.CoordinationChecks (dottedFaults, dottedLines)
import Test.CoordinationLayout (Checked, checkedAll, checkedFixed)
import Test.Deferred (deferred)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.Generators (at)
import Test.LayoutFixtures (fixtureSettings, level, line)
import Test.Metrics (referenceMetrics)
import Test.PhraseAnalyses (the)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Strokes = { light ∷ Stroke, dotted ∷ Stroke }

layoutCoordinatedCrossingsSpec ∷ Spec Unit
layoutCoordinatedCrossingsSpec =
  describe "Features.Layout, coordinated modifiers' crossings" do
    it "records C12's three slants, each above and below, with its line" do
      withChecked mentalMoralMuscular \strokes checked → do
        let
          p = firstConjunct checked.drawing
          upper x =
            { from: at x 0, to: at (x + 1605) 2140, stroke: strokes.light }
          recordedIn crossing = flip Array.elem crossing.slants <<< upper
          shown crossing =
            { line: crossing.line
            , uppers: map (recordedIn crossing) [ p, p + 6344, p + 10768 ]
            , slants: Array.length crossing.slants
            }
        map shown checked.crossings `shouldEqual`
          [ { line: dottedAt strokes (p + 1603) (p + 12372)
            , uppers: [ true, true, true ]
            , slants: 6
            }
          ]
    it "rejects a dotted line crossing another coordination's slant" do
      withChecked twoCoordinations \strokes checked →
        either fail (_ `shouldEqual` { drawn: [], planted: 1 })
          (foreignFaults strokes checked)
    it "reports a stroke and a label planted across C12's dotted line" do
      withChecked mentalMoralMuscular \strokes checked → do
        let
          drawing = checked.drawing
          p = firstConjunct drawing
          extra =
            [ line strokes.light (p + 3000) 1000 (p + 3000) 3000
            , level "x" (p + 4000) 2200
            ]
          planted = drawing { primitives = drawing.primitives <> extra }
          faults = dottedFaults referenceMetrics checked.crossings
        Array.length (faults planted) `shouldEqual` 2
        faults drawing `shouldEqual` []
    it "reports diagonals planted across C12's dotted line, not its slants" do
      withChecked mentalMoralMuscular \strokes checked → do
        let
          drawing = checked.drawing
          p = firstConjunct drawing
          through = line strokes.light (p + 7000) 1338 (p + 8200) 2938
          fromLine = line strokes.light (p + 3000) 0 (p + 4800) 2400
          shaped = line strokes.light (p + 3000) 0 (p + 4605) 2140
          planted extra = drawing { primitives = drawing.primitives <> extra }
          faults = dottedFaults referenceMetrics checked.crossings
        map (Array.length <<< faults <<< planted)
          [ [ through ], [ fromLine ], [ shaped ], [ through, fromLine ] ]
          `shouldEqual` [ 1, 1, 1, 2 ]
    it "crosses nothing with C12 to C15's dotted lines but their slants" do
      deferred \_ → for_ coordinated \analysis →
        either fail (allClear referenceMetrics)
          (checkedFixed fixtureSettings analysis)
    it "crosses nothing but their slants in EB Garamond" $ deferred \_ →
      withGaramond (garamondSettings unit) \metrics style →
        for_ coordinated \analysis →
          either fail (allClear metrics) (checkedAll style analysis)
  where
  coordinated =
    [ mentalMoralMuscular
    , deliberatelyAndPresumptuously
    , heroOfTheBook
    , sortOfGunpowder
    ]
  allClear metrics drawings = map (faultsIn metrics) drawings
    `shouldEqual` map (const { lines: 1, faults: [] }) drawings
  faultsIn metrics checked =
    { lines: Array.length (dottedLines checked.drawing)
    , faults: dottedFaults metrics checked.crossings checked.drawing
    }

-- | The faults of the drawing of two coordinations as laid, and how many
-- | there are once a slant is laid across the first's dotted line and
-- | recorded with the second's.
foreignFaults ∷ Strokes → Checked → Either String Foreign
foreignFaults strokes checked = case checked.crossings of
  [ first, second ] → Right (plantedFaults strokes checked first second)
  _ → Left "not two crossings"

-- | The faults as laid, and how many once planted.
type Foreign = { drawn ∷ Array String, planted ∷ Int }

-- | The faults of the drawing as laid, and how many once a slant is laid
-- | across the first crossing's line and recorded with the second's.
plantedFaults ∷ Strokes → Checked → Crossing → Crossing → Foreign
plantedFaults strokes checked first second =
  { drawn: faults checked.crossings checked.drawing
  , planted: Array.length (faults crossings drawing)
  }
  where
  faults = dottedFaults referenceMetrics
  planted = across strokes first.line
  drawing = checked.drawing
    { primitives = checked.drawing.primitives <> [ SegmentPrimitive planted ]
    }
  crossings = [ first, second { slants = second.slants <> [ planted ] } ]

-- | "The mental and moral powers sin deliberately and presumptuously.":
-- | two coordinations in one drawing, each dotted line recorded with its
-- | own slants (review round 3, F4).
twoCoordinations ∷ Analysis
twoCoordinations = analysisOf sentence []
  (clauseOf powers (verb "sin" []) Nothing [ adverbs ])
  where
  sentence =
    "The mental and moral powers sin deliberately and presumptuously."
  powers = phrase "powers" [ the "The", adjectives ]
  adjectives = nounsCoordinated (adjective "mental")
    (NonEmptyArray.singleton (conjunction "and" (adjective "moral")))
  adverbs = verbsCoordinated (adverb "deliberately")
    (NonEmptyArray.singleton (conjunction "and" (adverb "presumptuously")))

-- | A slant along (3, 4), 1200 by 1600 long, centered on the dotted line a
-- | quarter of the way along it.
across ∷ Strokes → Segment → Segment
across strokes dotted =
  { from: moved (-600) (-800), to: moved 600 800, stroke: strokes.light }
  where
  Geometry.Point from = dotted.from
  Geometry.Point to = dotted.to
  quarter = Geometry.divideRoundingDown
    (to.x <> Geometry.negateUnits from.x)
    4
  point = Geometry.Point { x: from.x <> quarter, y: from.y }
  moved x y = Geometry.displace point
    (Geometry.Offset { x: Geometry.fromInt x, y: Geometry.fromInt y })

-- | The analysis's one drawing with the fixed metric and its recorded
-- | crossings, and the strokes.
withChecked ∷ Analysis → (Strokes → Checked → Aff Unit) → Aff Unit
withChecked analysis check = deferred found
  where
  found _ = case strokesAndChecked analysis of
    Right { strokes, checked } → check strokes checked
    Left reason → fail reason

-- | The analysis's one drawing with the fixed metric and its recorded
-- | crossings, and the strokes.
strokesAndChecked
  ∷ Analysis → Either String { strokes ∷ Strokes, checked ∷ Checked }
strokesAndChecked analysis = do
  light ← note "light" (mkStroke (Geometry.fromInt 75) Solid)
  dotted ← note "dotted" (mkStroke (Geometry.fromInt 75) Dotted)
  drawings ← checkedFixed fixtureSettings analysis
  checked ← note "not one drawing" (onlyOne drawings)
  pure { strokes: { light, dotted }, checked }

-- | The one item, if there is exactly one.
onlyOne ∷ ∀ a. Array a → Maybe a
onlyOne items = case items of
  [ item ] → Just item
  _ → Nothing

-- | The dotted line at C12's depth, from one x to another.
dottedAt ∷ Strokes → Int → Int → Segment
dottedAt strokes from to =
  { from: at from 2138, to: at to 2138, stroke: strokes.dotted }
