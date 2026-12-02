-- | Two regressions of the leg (P2-T02, review round 1): a dependent's
-- | slant and leg take its principal's role whatever role the diagram
-- | gives the dependent (ruling 3, F5), drawn through the public layout
-- | entry point; and the first leg clears the words on the line its
-- | principal hangs from as a slanted word does (T04b ruling 2, F4),
-- | at least max(hang gap, descent - text gap + em / 16) below the
-- | line's centre, here in EB Garamond with the hang gap at 76, which
-- | `mkStyle` accepts and which leaves the descenders the deeper reach;
-- | and a second leg leaves its principal below the principal's word, as
-- | well as below the dependent before it, so it never crosses the word;
-- | and a leg under a leg, which carries no text, leaves by the hang gap
-- | alone (review round 2, F2); and a first leg that would not pass ahead
-- | of its principal's word leaves below it (review round 3, F1).
module Test.Features.LayoutLegRoles (layoutLegRolesSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Variant (Variant)
import Domain.Diagram
  ( Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  )
import Domain.Geometry (Point(..), fromInt, toBigInt)
import Domain.Primitive
  ( Drawing
  , Primitive(..)
  , Segment
  , strokeWidth
  )
import Domain.TextMetrics
  ( TextMetrics
  , lengthUnits
  , mkLength
  , noLength
  )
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
import Test.CorpusAnalyses (stillMoreRapidly)
import Test.GaramondLayout
  ( drawnAll
  , drawnWith
  , garamondSettings
  , withGaramond
  )
import Test.LayoutFixtures (drawnDiagram, fixtureSettings, laidOut)
import Test.Metrics (fixedMetrics)
import Test.LayoutLegChecks (labelNamed, levelLegs, ownSlant)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutLegRolesSpec ∷ Spec Unit
layoutLegRolesSpec = describe "Features.Layout, a leg's role and depth" do
  it "draws a Secondary dependent of a Primary principal as Primary" do
    map widthsOf (drawnDiagram referenceSettings (mixed Primary Secondary))
      `shouldEqual` Right
        { legs: [ heavy, heavy ], very: Just heavy, still: Just heavy }
  it "draws a Primary dependent of a Secondary principal as Secondary" do
    map widthsOf (drawnDiagram referenceSettings (mixed Secondary Primary))
      `shouldEqual` Right
        { legs: [ light, light ], very: Just light, still: Just light }
  it "keeps the first leg clear of the line's words at a small hang gap" do
    withGaramond smallHangGap \metrics style →
      map (legsClearOfLine metrics)
        (drawnWith style (subjectWith [ quietlyVery ]))
        `shouldEqual` Right { faults: [], clear: [ true ] }
  it "hangs a leg under a leg by the hang gap alone (C03, hang gap 76)" do
    -- "more" hangs from the first leg, which carries no text, so its leg
    -- leaves at the least t with 8 t ≥ 2 × 76 + 75, t = 29, 4 × 29 = 116
    -- below the first leg at y = 440: y = 556. Only the first leg, under
    -- the labelled line, keeps the descenders' reach.
    withGaramond smallHangGap \metrics style →
      map (map (legHeightsAndFaults metrics))
        (drawnAll style stillMoreRapidly)
        `shouldEqual` Right
          [ { heights: [ BigInt.fromInt 440, BigInt.fromInt 556 ]
            , faults: []
            }
          ]
  it "leaves a first leg below its principal's word when not ahead of it" do
    -- The reviewer's style (round 3, F1): the fixed metric with an ascent
    -- of 5, text and hang gaps 76. The word starts a = 99 steps down;
    -- a leg 105 steps down (y = 420) is not 25 t + 2 × 150 + 5 × (100
    -- + 2) ≤ 25 a ahead of it, so it leaves below the word's box, whose
    -- foot is 5,918: 8 t ≥ 2 (5,918 + 100) + 150, t = 1,524, y = 6,096.
    map (legHeightsAndFaults shortAscent <<< legsAndLabels)
      (shortAscentStyle >>= flip laidOut (subjectWith [ quietlyPrimary ]))
      `shouldEqual` Right
        { heights: [ BigInt.fromInt 6096 ], faults: [] }
  it "leaves a second leg below its principal's word, not through it" do
    withGaramond garamondSettings \metrics style →
      map (faultsAndLegs metrics)
        (drawnWith style (subjectWith [ extraordinarily ]))
        `shouldEqual` Right { faults: [], legs: 2 }
  where
  extraordinarily = Slant
    { role: Secondary
    , word: "extraordinarily"
    , dependents:
        [ Slant { role: Secondary, word: "so", dependents: [] }
        , Slant { role: Secondary, word: "very", dependents: [] }
        ]
    }
  heavy = BigInt.fromInt 150
  light = BigInt.fromInt 75
  quietlyVery = quietlyIn Secondary
  quietlyPrimary = quietlyIn Primary
  quietlyIn role = Slant
    { role
    , word: "quietly"
    , dependents: [ Slant { role, word: "very", dependents: [] } ]
    }

referenceSettings ∷ Settings
referenceSettings = settingsAt (fromInt 1600)

-- | The fixed metric with an ascent of 5 (review round 3, F1).
shortAscent ∷ TextMetrics
shortAscent = (fixedMetrics 1600)
  { ascent = fromMaybe noLength (mkLength (fromInt 5)) }

-- | The fixtures' settings with text and hang gaps of 76, in the short
-- | ascent's style, or why `mkStyle` refused it.
shortAscentStyle ∷ Either String Style
shortAscentStyle = lmap show closed
  where
  settings = fixtureSettings { textGap = fromInt 76, hangGap = fromInt 76 }
  closed =
    mkStyle shortAscent settings ∷ Either (Variant (StyleErrors ())) Style

-- | EB Garamond's settings with the hang gap at 76: above half the
-- | Primary width, 75, as T04b ruling 4 requires, and well short of the
-- | reach of the line's descenders.
smallHangGap ∷ Settings
smallHangGap = garamondSettings { hangGap = fromInt 76 }

-- | "quietly" in the principal's role under "entertainment", "very" in
-- | the dependent's role hanging from it, and "still" in the dependent's
-- | role hanging from "very".
mixed ∷ Role → Role → Diagram
mixed principalRole dependentRole = subjectWith
  [ Slant
      { role: principalRole
      , word: "quietly"
      , dependents: [ dependent "very" [ dependent "still" [] ] ]
      }
  ]
  where
  dependent word dependents = Slant { role: dependentRole, word, dependents }

type Widths =
  { legs ∷ Array BigInt, very ∷ Maybe BigInt, still ∷ Maybe BigInt }

-- | The widths of the legs and of the dependents' slants.
widthsOf ∷ Drawing → Widths
widthsOf drawing =
  { legs: map widthOf (levelLegs drawing)
  , very: slantWidth "very"
  , still: slantWidth "still"
  }
  where
  slantWidth word = do
    label ← labelNamed word drawing
    widthOf <$> ownSlant referenceSettings.textGap drawing label

widthOf ∷ Segment → BigInt
widthOf segment = toBigInt (strokeWidth segment.stroke)

-- | The clearance faults at the small hang gap, and for each leg whether
-- | it lies clear of the line.
legsClearOfLine
  ∷ TextMetrics → Drawing → { faults ∷ Array String, clear ∷ Array Boolean }
legsClearOfLine metrics drawing =
  { faults: clearanceFaults metrics smallHangGap.textGap drawing
  , clear: map (clearOfLine metrics) (levelLegs drawing)
  }

-- | The heights of the legs, top to bottom, and the clearance faults at
-- | the small hang gap.
legHeightsAndFaults
  ∷ TextMetrics
  → Drawing
  → { heights ∷ Array BigInt, faults ∷ Array String }
legHeightsAndFaults metrics drawing =
  { heights: Array.sort (map (yOf <<< _.from) (levelLegs drawing))
  , faults: clearanceFaults metrics smallHangGap.textGap drawing
  }

-- | The legs and every label, without the other strokes: the short
-- | ascent's descenders, 320 below words that stand 76 off their lines,
-- | cross those lines by design (T04b ruling 1), so only the legs are
-- | judged against the words.
legsAndLabels ∷ Drawing → Drawing
legsAndLabels drawing = drawing
  { primitives = Array.filter isLabel drawing.primitives
      <> map SegmentPrimitive (levelLegs drawing)
  }
  where
  isLabel (LabelPrimitive _) = true
  isLabel _ = false

-- | The clearance faults in EB Garamond, and how many legs are drawn.
faultsAndLegs
  ∷ TextMetrics → Drawing → { faults ∷ Array String, legs ∷ Int }
faultsAndLegs metrics drawing =
  { faults: clearanceFaults metrics garamondSettings.textGap drawing
  , legs: Array.length (levelLegs drawing)
  }

-- | Whether the leg's top, half its width above its centre, lies at
-- | least max(hang gap, descent - text gap + em / 16) below the centre
-- | of the line, y = 0; in halves, 2 y - width ≥ 2 × that.
clearOfLine ∷ TextMetrics → Segment → Boolean
clearOfLine metrics leg = BigInt.fromInt 2 * yOf leg.from - widthOf leg
  >= BigInt.fromInt 2 * max hangGap descenders
  where
  hangGap = toBigInt smallHangGap.hangGap
  descent = toBigInt (lengthUnits metrics.descent)
  descenders = descent - toBigInt smallHangGap.textGap + sixteenth
  sixteenth = BigInt.fromInt 100

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y

-- | "entertainment | was" with the slants under the subject.
subjectWith ∷ Array Branch → Diagram
subjectWith branches = ClauseDiagram
  { role: Primary
  , first: Plain { words: NonEmptyArray.singleton "entertainment", branches }
  , rest:
      [ { divider: SubjectPredicate Primary
        , slot: Plain { words: NonEmptyArray.singleton "was", branches: [] }
        }
      ]
  }
