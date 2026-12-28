-- | A descending conjunction keeps a hair from the conjuncts on either
-- | side of it (G4b step 4, b), in EB Garamond and the reference
-- | settings, measured between the boxes as drawn, apart from layout's
-- | own code (`Test.OverlapMargin`): "yet"'s ink box, a tall letter above
-- | its base and as deep as its "y", against each neighbor's word box and
-- | descender boxes (`Test.DescenderChecks`). In "Men sin young yet
-- | jaded." the gap is wider than the slants' strokes alone (a) and the
-- | least distance between slants (c) ask, so the words decide it (b);
-- | in "Men sin young yet jaded yet old." the first "yet" has a conjunct
-- | hung below the dashed line on each side, neither the last. With the
-- | fixed metric and a "j" inked far past "jaded"'s box, "yet" keeps a
-- | hair from that "j" too (ruling R22).
module Test.Features.LayoutCoordinatedClear
  ( layoutCoordinatedClearSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either, note)
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant)
import Domain.Diagram (Role(..))
import Domain.Geometry (Point(..), toBigInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.CoordinationSpacing
  ( leftClearance
  , marginsOf
  , rightClearance
  )
import Features.Layout.ForkWritten (labelOf)
import Features.Layout.SlantSpacing (Support(..), spacingBetween)
import Features.Layout.Style (Style, StyleErrors, mkStyle)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Analyses (adverb, analysisOf, clauseOf, phrase, verb)
import Test.Compounds (conjunction)
import Test.CoordinatedAnalyses (verbsCoordinated)
import Test.CoordinationLayout (checkedAll)
import Test.Deferred (deferred)
import Test.DescenderChecks (descenderShapes)
import Test.DrawingShapes (placedText)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutDiagrams (segmentsOf)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.LayoutFixtures (fixtureSettings)
import Test.Metrics (descendingMetrics, inkMetrics)
import Test.Overlap (Polygon)
import Test.OverlapMargin (apartBy)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | A hair at 1600: an em / 16.
hair ∷ BigInt
hair = BigInt.fromInt 100

layoutCoordinatedClearSpec ∷ Spec Unit
layoutCoordinatedClearSpec =
  describe "Features.Layout, a descending conjunction between conjuncts" do
    it "keeps yet a hair from the j of jaded, between their boxes" $
      deferred \_ → withGaramond (garamondSettings unit) \metrics style →
        either fail (_ `shouldEqual` { boxes: true, apart: true })
          (jadedApart metrics style)
    it "widens the gap past what a and c ask, for the words beside yet" $
      deferred \_ → withGaramond (garamondSettings unit) \_ style →
        either fail (_ `shouldEqual` true) (widenedByWords style)
    it "keeps yet a hair from both neighbors where neither is the last" $
      deferred \_ → withGaramond (garamondSettings unit) \metrics style →
        either fail (_ `shouldEqual` { young: true, jaded: true })
          (bothApart metrics style)
    it "keeps yet a hair from a j inked past jaded's box, fixed metric" $
      deferred \_ →
        either fail (_ `shouldEqual` { boxes: 1, apart: true })
          (deepJApart unit)

-- | The fixed metric at 1600, "y" inked 500 down and "j" from 0 to 400
-- | and 1200 down, far past the font's descent of 320 (my6llyls-uyi52h
-- | F1): "jaded"'s word box alone would let "yet"'s ink box into its "j".
deepJMetrics ∷ TextMetrics
deepJMetrics = descendingMetrics
  [ Tuple "y" { left: -200, right: 900, depth: 500 }
  , Tuple "j" { left: 0, right: 400, depth: 1200 }
  ]

-- | How many descender boxes "jaded" has in "Men sin old yet jaded.",
-- | and whether "yet"'s ink box keeps a hair from each.
deepJApart ∷ Unit → Either String { boxes ∷ Int, apart ∷ Boolean }
deepJApart _ = do
  style ← lmap show (styled unit)
  drawing ← drawingOf style (yetJoined "old" "jaded" [])
  yet ← yetBox deepJMetrics drawing
  jaded ← note "no jaded" (labelNamed "jaded" drawing)
  let boxes = map _.polygon (descenderShapes deepJMetrics jaded)
  pure
    { boxes: Array.length boxes
    , apart: Array.all (apartBy hair yet) boxes
    }
  where
  styled _ =
    mkStyle deepJMetrics fixtureSettings
      ∷ Either (Variant (StyleErrors ())) Style

-- | "Men sin" with the adverbs given joined by "yet".
yetJoined ∷ String → String → Array String → Analysis
yetJoined first second others = analysisOf sentence [] clause
  where
  sentence = "Men sin "
    <> Array.intercalate " yet " ([ first, second ] <> others)
    <> "."
  clause = clauseOf (phrase "Men" []) (verb "sin" []) Nothing
    [ verbsCoordinated (adverb first)
        (NonEmptyArray.cons' (gap second) (map gap others))
    ]
  gap word = conjunction "yet" (adverb word)

-- | The one drawing of the analysis.
drawingOf ∷ Style → Analysis → Either String Drawing
drawingOf style analysis = do
  drawings ← checkedAll style analysis
  checked ← note "not one drawing" (Array.head drawings)
  pure checked.drawing

-- | "yet"'s ink box as drawn, the first in the drawing.
yetBox ∷ TextMetrics → Drawing → Either String Polygon
yetBox metrics drawing = do
  yet ← note "no yet" (labelNamed "yet" drawing)
  note "no box" (placedText (inkMetrics metrics "yet") yet).polygon

-- | A word's full box and descender boxes as drawn.
wordBoxes ∷ TextMetrics → Drawing → String → Either String (Array Polygon)
wordBoxes metrics drawing word = do
  label ← note ("no " <> word) (labelNamed word drawing)
  full ← note "no box" (placedText metrics label).polygon
  pure ([ full ] <> map _.polygon (descenderShapes metrics label))

-- | Whether "jaded" has descender boxes, and "yet" keeps a hair from each
-- | and from its word box.
jadedApart
  ∷ TextMetrics → Style → Either String { boxes ∷ Boolean, apart ∷ Boolean }
jadedApart metrics style = do
  drawing ← drawingOf style (yetJoined "young" "jaded" [])
  yet ← yetBox metrics drawing
  jaded ← wordBoxes metrics drawing "jaded"
  pure
    { boxes: Array.length jaded > 1
    , apart: Array.all (apartBy hair yet) jaded
    }

-- | Whether the first gap is wider than (a) and (c) alone ask for "yet".
widenedByWords ∷ Style → Either String Boolean
widenedByWords style = do
  drawing ← drawingOf style (yetJoined "young" "jaded" [])
  label ← lmap show (labelOf style true "yet")
  young ← slantTop drawing "young"
  jaded ← slantTop drawing "jaded"
  let
    margins = marginsOf style (UnderWords Primary) Secondary Connector
    room = toBigInt
      ( leftClearance margins label.size.descent
          <> label.size.advance
          <> rightClearance margins
      )
    least = toBigInt (spacingBetween style Secondary Secondary)
  pure (jaded - young > max room least)

-- | Whether the first "yet" of three keeps a hair from "young" and from
-- | "jaded", neither the last.
bothApart
  ∷ TextMetrics → Style → Either String { young ∷ Boolean, jaded ∷ Boolean }
bothApart metrics style = do
  drawing ← drawingOf style (yetJoined "young" "jaded" [ "old" ])
  yet ← yetBox metrics drawing
  young ← wordBoxes metrics drawing "young"
  jaded ← wordBoxes metrics drawing "jaded"
  pure
    { young: Array.all (apartBy hair yet) young
    , jaded: Array.all (apartBy hair yet) jaded
    }

-- | Where the slant that carries the word leaves the line: its own top,
-- | or the top of the stroke above it, for a conjunct hung below the
-- | dashed line.
slantTop ∷ Drawing → String → Either String BigInt
slantTop drawing word = do
  label ← note ("no " <> word) (labelNamed word drawing)
  slant ← note "no slant" (ownSlant textGap drawing label)
  pure (xAt (maybe slant.from _.from (above slant)))
  where
  textGap = (garamondSettings unit).textGap
  above slant = Array.find (endsAt slant.from) (segmentsOf drawing)
  endsAt point segment = segment.to == point

xAt ∷ Point → BigInt
xAt (Point point) = toBigInt point.x
