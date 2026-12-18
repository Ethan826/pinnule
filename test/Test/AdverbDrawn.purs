-- | A relative adverb's slant as a drawing shows it, read from its
-- | primitives alone (P3-T02c ruling 5): the one connector runs on, in a
-- | straight line, into a solid slant of the modifier stroke whose foot
-- | stands on a level stroke below it; the slant is as long as its least
-- | length or its word needs, whichever is more, its word above the line
-- | by the text gap and a step shorter not; the verb's words start the
-- | text gap after the slant and its word; and the foot is the leftmost
-- | point at which the slant and its continuation, as one upward strip
-- | from the foot as wide as the wider stroke's reach and the margin each
-- | side, clear the clause: a unit further left they do not.
module Test.AdverbDrawn
  ( Rule
  , adverbFaults
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum)
import Data.Maybe (maybe)
import Domain.Geometry (Units, toBigInt)
import Domain.Primitive
  ( Drawing
  , Label
  , Pattern(..)
  , Segment
  , Stroke
  , strokePattern
  )
import Domain.TextMetrics (TextMetrics)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingShapes (labelOf, placedStroke, placedText, segmentsOf)
import Test.Overlap (interiorsMeet)
import Test.RelativeConnectors (connectorsOf)
import Test.RelativeDrawn (Clearing, labelNamed, movedLeft, rayClears, x, y)

-- | What the reader needs beside the drawing: the metrics, the strip's
-- | clearing, the modifier stroke, the slant's least length, the text
-- | gap, and the adverb's and the verb's words as drawn.
type Rule =
  { metrics ∷ TextMetrics
  , clearing ∷ Clearing
  , stroke ∷ Stroke
  , leastSlant ∷ Units
  , textGap ∷ Units
  , adverb ∷ String
  , verb ∷ String
  }

-- | Each fact of ruling 5 the drawing breaks, by name.
adverbFaults ∷ Rule → Drawing → Array String
adverbFaults rule drawing = case connectorsOf drawing of
  [ connector ] → oneConnector rule drawing connector
  found → countFault found

-- | The faults of the drawing's one connector and its slant.
oneConnector ∷ Rule → Drawing → Segment → Array String
oneConnector rule drawing connector = maybe
  [ "the connector runs into no slant" ]
  (slantFaults rule drawing connector)
  (Array.find (continuing connector) (allSegments drawing))

-- | How many connectors were drawn, where one should be.
countFault ∷ Array Segment → Array String
countFault found = [ show (Array.length found) <> " connectors, not 1" ]

allSegments ∷ Drawing → Array Segment
allSegments drawing = Array.concatMap segmentsOf drawing.primitives

-- | Whether the segment leaves the connector's lower end along it.
continuing ∷ Segment → Segment → Boolean
continuing connector segment = segment.from == connector.to
  && (x segment.to - x segment.from) * four == (y segment.to - y segment.from)
    * three
  && x segment.to > x segment.from

slantFaults ∷ Rule → Drawing → Segment → Segment → Array String
slantFaults rule drawing connector slant =
  check (slant.stroke == rule.stroke) "the slant is not the modifier stroke"
    <> check (strokePattern slant.stroke == Solid) "the slant is not solid"
    <> check (Array.any (holdsFoot slant) (allSegments drawing))
      "the slant's foot stands on no line"
    <> maybe [ "no label for the adverb" ] (wordFaults rule drawing slant)
      (labelNamed rule.adverb drawing)
    <> check (clearsAt 0) "the strip from the foot meets the clause"
    <> check (not (clearsAt 1 && wordClearAt 1))
      "the foot could stand further left"
  where
  clearsAt units = rayClears rule.metrics rule.clearing apart
    { anchor: connector.from, port: movedLeft units slant.to }
  wordClearAt units = not
    ( Array.any (meetsAny (Array.mapMaybe _.polygon others))
        (map (shiftedLeft units) word)
    )
  word = Array.mapMaybe _.polygon
    ( map (placedText rule.metrics)
        (Array.filter isAdverb (Array.mapMaybe labelOf drawing.primitives))
    )
  isAdverb label = label.text == rule.adverb
  others = map placedStroke (Array.concatMap segmentsOf apart.primitives)
    <> map (placedText rule.metrics) (Array.mapMaybe labelOf apart.primitives)
  meetsAny polygons polygon = Array.any (interiorsMeet polygon) polygons
  shiftedLeft units = map
    (\vertex → vertex { x = vertex.x - ten * BigInt.fromInt units })
  apart = drawing
    { primitives = Array.filter (not <<< ownPart) drawing.primitives }
  ownPart primitive =
    Array.any (_ `Array.elem` [ connector, slant ])
      (segmentsOf primitive)
      || map _.text (labelOf primitive) == pure rule.adverb

-- | Whether the level solid segment holds the slant's foot.
holdsFoot ∷ Segment → Segment → Boolean
holdsFoot slant line = y line.from == y line.to
  && y line.from == y slant.to
  && strokePattern line.stroke == Solid
  && min (x line.from) (x line.to) <= x slant.to
  && x slant.to <= max (x line.from) (x line.to)

-- | The word's height above the line, the slant's length, and where the
-- | verb's words start.
wordFaults ∷ Rule → Drawing → Segment → Label → Array String
wordFaults rule drawing slant _ =
  check (lowest <= lineParts - gapParts) "the word is not above the line"
    <> check (steps * five >= toBigInt rule.leastSlant || needed)
      "the slant is shorter than its least"
    <> check (not shorterWould) "the slant is longer than its rule says"
    <> maybe [ "no label for the verb" ] startFaults
      (labelNamed rule.verb drawing)
  where
  word = Array.mapMaybe _.polygon
    (map (placedText rule.metrics) (Array.filter isAdverb labels))
  labels = Array.mapMaybe labelOf drawing.primitives
  isAdverb label = label.text == rule.adverb
  slantPolygon = Array.fromFoldable (placedStroke slant).polygon
  lowest = maybe zero identity (maximum (map _.y (Array.concat word)))
  rightmost = maybe zero identity
    (maximum (map _.x (Array.concat (word <> slantPolygon))))
  lineParts = ten * y slant.to
  gapParts = ten * toBigInt rule.textGap
  steps = (y slant.to - y slant.from) / four
  needed = lowest + ten * four > lineParts - gapParts
  shorterWould = (steps - one) * five >= toBigInt rule.leastSlant
    && lowest + ten * four <= lineParts - gapParts
  startFaults verb = check
    (x verb.start == ceilingParts rightmost + toBigInt rule.textGap)
    "the verb's words do not start the text gap after the slant's word"

-- | Tenths, rounded up to whole units.
ceilingParts ∷ BigInt → BigInt
ceilingParts tenths = negate (floorParts (negate tenths))

-- | Tenths, rounded down to whole units.
floorParts ∷ BigInt → BigInt
floorParts tenths
  | tenths >= zero = tenths / ten
  | otherwise = negatedCeiling tenths

-- | The floor of a negative count of tenths, in units.
negatedCeiling ∷ BigInt → BigInt
negatedCeiling tenths = negate ((negate tenths + ten - one) / ten)

check ∷ Boolean → String → Array String
check holds fault
  | holds = []
  | otherwise = [ fault ]

three ∷ BigInt
three = BigInt.fromInt 33

four ∷ BigInt
four = BigInt.fromInt 56

five ∷ BigInt
five = BigInt.fromInt 65

ten ∷ BigInt
ten = BigInt.fromInt 275210 -- twice LCM(5, 65, 73, 29), G4a R12
