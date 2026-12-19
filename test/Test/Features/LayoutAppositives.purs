-- | An appositive on its noun's line (P2-T05 ruling 4, session ruling
-- | R1): the noun's words, a word space, then the label "( words" and,
-- | a word space on, ")" on the same baseline and the same stroke of
-- | line; the noun's branches under the noun's words
-- | and the appositive's under its own, from its first word on. A noun
-- | branch reaching past where "(" would stand pushes the appositive on
-- | until its branches fit after the noun's, by Kennedy's fit with an
-- | em / 16, and no further. The fixed metric at 1600 and the reference
-- | settings: a code point advances 960, the padding is 400.
module Test.Features.LayoutAppositives (layoutAppositivesSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Foldable (foldl, maximum, minimum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Diagram
  ( Apposition(..)
  , Branch(..)
  , Diagram
  , Part(..)
  , Role(..)
  , Slot
  )
import Domain.Extent
  ( Extent
  , extentOf
  , fit
  , merge
  , noExtent
  , shiftExtent
  )
import Domain.Geometry (Point(..), fromInt, toBigInt)
import Domain.Primitive (Drawing, Segment, rightward)
import Effect.Aff (Aff)
import JS.BigInt (BigInt)
import Test.Deferred (deferred)
import Test.DescendersLayout (drawnWith, faultsOf, hangingXs, relativeXs, whole)
import Test.DrawingShapes (labelOf, placedStroke, placedText, segmentsOf)
import Test.LayoutDiagrams (clause, isLevel, isUpright, labelsOf, slotOf)
import Test.Metrics (referenceMetrics)
import Test.Overlap (Polygon, partsPerUnit)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutAppositivesSpec ∷ Spec Unit
layoutAppositivesSpec = describe "Features.Layout, appositives" do
  it "writes the noun, a word space, \"( cd\" and \")\" on the same baseline"
    $ deferred \_ →
        -- Relative to the noun, "ab" advances 1920, a space adds 960,
        -- "( cd" starts at 2880 and advances 3840; another space puts
        -- ")" at 7680. G2d moves this whole sequence with its stretch.
        map (relativeLabels <<< Array.take 3 <<< levelLabels)
          (drawnWith [] (subjectOf beside)) `shouldEqual` Right
          ( Just
              [ { text: "ab", x: zero }
              , { text: "( cd", x: whole 2880 }
              , { text: ")", x: whole 7680 }
              ]
          )
  it "hangs each group's branches under its own words" $ deferred \_ →
    -- The noun's attachment is at its start. The opening label starts
    -- at 2880 and "cd" starts 1920 into it. The attachments under
    -- "cd" are 4800 and 4800 + 1858. R15 moves the groups rigidly.
    map (relativeXs "ab") (drawnWith [] (subjectOf beside))
      `shouldEqual` Right (Just (map whole [ 0, 4800, 6658 ]))
  it "draws the line under both as one stroke, on past \")\" and the padding"
    $ deferred \_ →
        -- With the appositive on the last slot, where nothing follows to
        -- carry the line on: one stroke from 0, ending no sooner than
        -- half a tall letter, 560, past the end of ")", which advances 960.
        map oneStrokePast (drawnWith [] (clause (slotOf "s" []) beside []))
          `shouldEqual` Right { strokes: 1, from: whole 0, past: true }
  it "draws a noun and an appositive with no fault" $ deferred \_ →
    faultsOf [] (subjectOf beside) `shouldEqual` Right []
  it "pushes the appositive past a wide noun branch, and no further"
    $ deferred \_ →
        either fail pushedJustFar (drawnWith [] (subjectOf pushed))
  where
  beside = withAppositive (slotOf "ab" [ "m" ]) "cd" [ "x", "y" ]
  pushed = withAppositive (slotOf "ab" []) { branches = [ ofLongObject ] }
    "cd"
    [ "lengthy" ]
  -- A phrase under "ab" whose object's horizontal runs far to the right,
  -- below where the longer modifier slant would hang.
  ofLongObject = Phrase
    { role: Secondary
    , preposition: "of"
    , dependents: []
    , object: Plain (slotOf "mmmmmmmmmm" [])
    , phraseDependents: []
    }

-- | The label starts after a word space and more, its branch under its
-- | words. The appositive's shapes fit after the noun's by an
-- | em / 16 apart, 100, in every band of 400 both occupy, and one unit
-- | further left they would not: Kennedy's fit, recomputed here from the
-- | drawing's own shapes (`Test.DrawingShapes`).
pushedJustFar ∷ Drawing → Aff Unit
pushedJustFar drawing = case nounStart, labelStart of
  Just noun, Just start → do
    (start - noun > whole 2880) `shouldEqual` true
    -- The noun's branch starts with the noun; "cd" starts 1920 into
    -- the opening label. The rigid translation preserves both offsets.
    hangingXs drawing `shouldEqual` [ noun, start + whole 1920 ]
    fitAfter (groupsOf start drawing) 0 `shouldEqual` Just (fromInt 0)
    fitAfter (groupsOf start drawing) (-1) `shouldEqual` Just (fromInt 1)
  _, _ → fail "no noun or appositive label"
  where
  nounStart = _.x <$> Array.find (_.text >>> eq "ab") (levelLabels drawing)
  labelStart = _.x <$> Array.find (_.text >>> eq "( cd")
    (levelLabels drawing)
  fitAfter groups moved = fit (fromInt 100) groups.noun
    (shiftExtent (fromInt moved) groups.appositive)

-- | The extents of the noun's shapes and of the appositive's, in bands of
-- | 400: each label and stroke but the baseline, the dividers and the
-- | predicate's word, the noun's starting before the appositive's label
-- | and the appositive's from there on.
groupsOf ∷ BigInt → Drawing → { noun ∷ Extent, appositive ∷ Extent }
groupsOf start drawing =
  { noun: extentOfAll (Array.filter (not <<< fromLabel) shapes)
  , appositive: extentOfAll (Array.filter fromLabel shapes)
  }
  where
  shapes = Array.concatMap shapesOf drawing.primitives
  fromLabel polygon = maybe false (_ >= start * partsPerUnit)
    (minimum (map _.x polygon))
  shapesOf primitive = strokeShapes primitive <> labelShapes primitive
  strokeShapes primitive = Array.mapMaybe (_.polygon <<< placedStroke)
    (Array.filter drawnOff (segmentsOf primitive))
  drawnOff segment = not (isLevel segment && yOf segment.from == zero)
    && not (isUpright segment)
  labelShapes primitive = Array.mapMaybe ownLabel
    (Array.fromFoldable (labelOf primitive))
  ownLabel label
    | label.text == "v" = Nothing
    | otherwise = polygonOf label
  polygonOf label = (placedText referenceMetrics label).polygon

extentOfAll ∷ Array Polygon → Extent
extentOfAll polygons = foldl merge noExtent
  (map (extentOf (fromInt 400)) polygons)

-- | The words written level on the baseline, by where they start: their
-- | text and their start along it.
levelLabels ∷ Drawing → Array { text ∷ String, x ∷ BigInt }
levelLabels drawing = map placed (Array.filter onBaseline (labelsOf drawing))
  where
  onBaseline label = label.direction == rightward && yOf label.start < zero
    && yOf label.start > whole (-400)
  placed label = { text: label.text, x: xOf label.start }

relativeLabels
  ∷ Array { text ∷ String, x ∷ BigInt }
  → Maybe (Array { text ∷ String, x ∷ BigInt })
relativeLabels labels = map relative (Array.head labels)
  where
  relative first = map (moved first.x) labels
  moved start label = label { x = label.x - start }

-- | How many strokes the baseline has, where the first starts, and
-- | whether the last ends at or past the end of ")" and the padding.
oneStrokePast
  ∷ Drawing → { strokes ∷ Int, from ∷ BigInt, past ∷ Boolean }
oneStrokePast drawing =
  { strokes: Array.length strokes
  , from: fromMaybe (whole (-1)) (minimum (map leftEnd strokes))
  , past: maybe false (_ >= closingEnd) (maximum (map rightEnd strokes))
  }
  where
  strokes = baselineStrokes drawing
  leftEnd segment = min (xOf segment.from) (xOf segment.to)
  rightEnd segment = max (xOf segment.from) (xOf segment.to)
  closingEnd = maybe (whole 0) (_ + whole (960 + 560))
    (_.x <$> Array.find (_.text >>> eq ")") (levelLabels drawing))

baselineStrokes ∷ Drawing → Array Segment
baselineStrokes drawing = Array.filter onBaseline
  (Array.concatMap segmentsOf drawing.primitives)
  where
  onBaseline segment = isLevel segment && yOf segment.from == zero

-- | "v" after a subject slot.
subjectOf ∷ Slot → Diagram
subjectOf subject = clause subject (slotOf "v" []) []

-- | The slot with an appositive of one word and the slants given.
withAppositive ∷ Slot → String → Array String → Slot
withAppositive slot word modifiers = slot
  { appositive = Just $ SimpleApposition
      { words: NonEmptyArray.singleton word, branches: map slant modifiers }
  }
  where
  slant modifier = Slant { role: Secondary, word: modifier, dependents: [] }

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
