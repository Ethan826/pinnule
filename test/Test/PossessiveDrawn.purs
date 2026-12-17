-- | A relative possessive's connector as a drawing shows it, read from
-- | its primitives alone (P3-T02c ruling 4): the one connector ends at a
-- | port; a level dashed leg runs right from the port to the middle of a
-- | solid slant along (33, 56), touching it there (R4); the leg meets no
-- | other stroke or label, apart from the slant's own word, whose
-- | descender band it may enter where no glyph has ink, as the clearance
-- | oracle checks (R7, `Test.DrawingChecks`), and a word whose ink
-- | moves the contact off the middle is read by `Test.PossessiveContact`
-- | instead (R8); the port's upward ray
-- | clears the clause, and a unit further right it does not, unless the
-- | leg is then the least it may be; and the drop from anchor to port is
-- | a whole number of lattice steps.
module Test.PossessiveDrawn
  ( Rule
  , whoseFaults
  , legOf
  , slantOf
  , middleOf
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Domain.Geometry (Point(..), Units, fromBigInt, toBigInt)
import JS.BigInt (BigInt)
import Domain.Primitive
  ( Drawing
  , Pattern(..)
  , Primitive
  , Segment
  , strokePattern
  )
import Domain.TextMetrics (TextMetrics)
import JS.BigInt as BigInt
import Test.DrawingShapes (labelOf, placedStroke, placedText, segmentsOf)
import Test.Metrics (advanceIn)
import Test.OwnLine (zoneCrossers)
import Test.Overlap (interiorsMeet)
import Test.RelativeConnectors (connectorsOf)
import Test.RelativeDrawn (Clearing, movedLeft, rayClears, x, y)

-- | What the reader needs beside the drawing: the metrics, the
-- | connector's clearing, the least length of a leg, and the text gap,
-- | to find the slant's own word.
type Rule =
  { metrics ∷ TextMetrics
  , clearing ∷ Clearing
  , leastLeg ∷ Units
  , textGap ∷ Units
  }

-- | Each fact of ruling 4 the drawing breaks, by name.
whoseFaults ∷ Rule → Drawing → Array String
whoseFaults rule drawing = case connectorsOf drawing of
  [ connector ] → oneConnector rule drawing connector
  found → countFault found

-- | The faults of the drawing's one connector and its leg.
oneConnector ∷ Rule → Drawing → Segment → Array String
oneConnector rule drawing connector = maybe
  [ "no level dashed leg leaves the port" ]
  (legFaults rule drawing connector)
  (legOf drawing connector)

-- | How many connectors were drawn, where one should be.
countFault ∷ Array Segment → Array String
countFault found = [ show (Array.length found) <> " connectors, not 1" ]

-- | The level dashed stroke that leaves the connector's port to the
-- | right, if any.
legOf ∷ Drawing → Segment → Maybe Segment
legOf drawing connector = Array.find leaving
  (Array.concatMap segmentsOf drawing.primitives)
  where
  leaving segment = segment.from == connector.to
    && y segment.to == y segment.from
    && x segment.to > x segment.from
    && strokePattern segment.stroke /= Solid

-- | The faults of the leg and the port it leaves.
legFaults ∷ Rule → Drawing → Segment → Segment → Array String
legFaults rule drawing connector leg = maybe
  [ "the leg ends on no solid slant" ]
  (slantFaults rule drawing connector leg)
  (slantOf drawing leg)

-- | The solid slant along (33, 56) the leg ends on, if any.
slantOf ∷ Drawing → Segment → Maybe Segment
slantOf drawing leg =
  Array.find (through leg.to) (Array.concatMap segmentsOf drawing.primitives)

-- | The faults once the slant the leg reaches is found.
slantFaults ∷ Rule → Drawing → Segment → Segment → Segment → Array String
slantFaults rule drawing connector leg slant =
  check (connector.to /= slant.from) "the connector ends at the slant's top"
    <> check (leg.to == middleOf slant)
      ("the leg meets the slant at " <> show leg.to <> ", not its middle")
    <> check (Array.null crossed) ("the leg meets " <> show crossed)
    <> check (rayClears rule.metrics rule.clearing drawing ends)
      "the port's ray meets the clause"
    <> check (atLeast || not clearsRight) "the port could stand further right"
    <> check (legLength >= toBigInt rule.leastLeg) "the leg is too short"
    <> check (drop `mod` BigInt.fromInt 56 == zero)
      "the drop is off the lattice"
  where
  ends = { anchor: connector.from, port: connector.to }
  legLength = x leg.to - x leg.from
  atLeast = legLength <= toBigInt rule.leastLeg
  clearsRight = rayClears rule.metrics rule.clearing drawing
    (ends { port = movedLeft (negate 1) connector.to })
  drop = y connector.to - y connector.from
  crossed = Array.mapMaybe (crossing leg)
    (Array.filter others drawing.primitives)
  others primitive = notOneOf [ leg, connector, slant ] primitive
    && not (ownWordOf rule slant primitive)
  crossing segment primitive = case meets rule.metrics segment primitive of
    true → Just (nameOf primitive)
    false → Nothing

-- | Whether the segment is a solid stroke down along (33, 56) through the
-- | point, its ends included.
through ∷ Point → Segment → Boolean
through point segment = strokePattern segment.stroke == Solid
  && dx * fall == dy * runPart
  && dx > zero
  && (x point - x segment.from) * fall == (y point - y segment.from) * runPart
  && y point >= y segment.from
  && y point <= y segment.to
  where
  dx = x segment.to - x segment.from
  dy = y segment.to - y segment.from

-- | The slant's middle as R4 places it: the whole number of steps of
-- | (33, 56) from its top nearest half its steps, the upper where two are as
-- | near.
middleOf ∷ Segment → Point
middleOf slant = Point
  { x: fromBigInt (x slant.from + runPart * halfSteps)
  , y: fromBigInt (y slant.from + fall * halfSteps)
  }
  where
  halfSteps = ((x slant.to - x slant.from) / runPart) / BigInt.fromInt 2

runPart ∷ BigInt
runPart = BigInt.fromInt 33

fall ∷ BigInt
fall = BigInt.fromInt 56

-- | Whether the primitive is the label the slant carries as its own line
-- | (`Test.OwnLine`).
ownWordOf ∷ Rule → Segment → Primitive → Boolean
ownWordOf rule slant primitive = maybe false carried (labelOf primitive)
  where
  carried label = maybe false (carriedAt label)
    (advanceIn rule.metrics label.text)
  carriedAt label advance = (crossersOf label advance).carrier == Just 0
  crossersOf label advance =
    zoneCrossers { label, advance, textGap: toBigInt rule.textGap } [ slant ]

-- | Whether the primitive draws none of the segments given.
notOneOf ∷ Array Segment → Primitive → Boolean
notOneOf segments primitive =
  Array.null (Array.intersect segments (segmentsOf primitive))

-- | Whether the segment's stroke meets the primitive's, or its label's.
meets ∷ TextMetrics → Segment → Primitive → Boolean
meets metrics segment primitive = Array.any (interiorsMeet own) others
  where
  own = maybe [] identity (placedStroke segment).polygon
  others = Array.mapMaybe _.polygon
    ( map placedStroke (segmentsOf primitive)
        <> map (placedText metrics) (Array.fromFoldable (labelOf primitive))
    )

nameOf ∷ Primitive → String
nameOf primitive = maybe "a stroke" _.text (labelOf primitive)

check ∷ Boolean → String → Array String
check holds fault
  | holds = []
  | otherwise = [ fault ]
