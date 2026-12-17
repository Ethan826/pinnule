-- | Where a drawn "whose" leg meets its slant, held to the owner's
-- | ruling R8 (P3-T02c; correction 4, F1) from the drawing and the
-- | clearance oracle alone, apart from layout's code: the contact is the
-- | slant's middle when the leg from there clears the word's descender
-- | ink; otherwise the nearest lattice point between the slant's ends
-- | that clears, the upper of two as near; and where none clears, the
-- | slant's foot. `contactFaults` moves the leg and its connector to each
-- | lattice point R8 prefers to the drawn contact (every point between
-- | the ends, for a contact at the foot) and requires the oracle
-- | (`Test.DrawingChecks`) to report the leg near a descender there.
module Test.PossessiveContactReader
  ( Found
  , foundIn
  , contactFaults
  , inkFaults
  , nearerFault
  , stepOf
  , stepsFrom
  , movedBy
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, note)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.String (Pattern(..), contains)
import Data.Tuple (Tuple(..))
import Domain.Geometry (Offset(..), Point, Units, displace, fromInt)
import Domain.Primitive (Drawing, Label, Primitive(..), Segment)
import Domain.TextMetrics (TextMetrics)
import JS.BigInt as BigInt
import Test.DrawingChecks (clearanceFaults)
import Test.DrawingShapes (labelOf)
import Test.PossessiveDrawn (legOf, slantOf)
import Test.RelativeConnectors (connectorsOf)
import Test.RelativeDrawn (x)

-- | A drawing's one connector, its leg, the slant the leg meets and the
-- | slant's word.
type Found =
  { drawing ∷ Drawing
  , connector ∷ Segment
  , leg ∷ Segment
  , slant ∷ Segment
  , word ∷ Label
  }

-- | The one drawing's connector, leg, slant and the word given.
foundIn ∷ String → Array Drawing → Either String Found
foundIn text drawings = do
  drawing ← note "not one drawing" (onlyOne drawings)
  connector ← note "not one connector" (onlyOne (connectorsOf drawing))
  leg ← note "no leg" (legOf drawing connector)
  slant ← note "no slant" (slantOf drawing leg)
  word ← note ("no label " <> show text)
    ( Array.find (_.text >>> eq text)
        (Array.mapMaybe labelOf drawing.primitives)
    )
  pure { drawing, connector, leg, slant, word }

onlyOne ∷ ∀ a. Array a → Maybe a
onlyOne items = case items of
  [ item ] → Just item
  _ → Nothing

-- | Each descender the drawn leg comes near, and each lattice point
-- | between the slant's ends that R8 prefers to the drawn contact and
-- | whose leg the oracle passes.
contactFaults ∷ TextMetrics → Units → Found → Array String
contactFaults metrics textGap found =
  inkFaults metrics textGap found 0
    <> map (nearerFault step) (Array.filter clear preferred)
  where
  steps = stepsFrom found.slant.from found.slant.to
  step = stepOf found
  preferred = Array.filter (preferredTo steps step) (innerSteps steps)
  clear candidate =
    Array.null (inkFaults metrics textGap found (candidate - step))

-- | The steps between a slant's ends, neither included.
innerSteps ∷ Int → Array Int
innerSteps steps =
  Array.mapWithIndex stepAfter (Array.replicate (steps - 1) unit)
  where
  stepAfter index _ = index + 1

-- | The fault of a contact at the step when the leg from the candidate,
-- | which R8 prefers, clears.
nearerFault ∷ Int → Int → String
nearerFault step candidate = "the leg from step " <> show candidate
  <> " clears, before step "
  <> show step

-- | The whole steps of (33, 56) from the slant's top to the contact.
stepOf ∷ Found → Int
stepOf found = stepsFrom found.slant.from found.leg.to

-- | Whether R8 tries the candidate before the step: every point between
-- | the ends before the foot; otherwise the nearer the middle, and the
-- | upper of two as near.
preferredTo ∷ Int → Int → Int → Boolean
preferredTo steps step candidate
  | step == steps = true
  | otherwise = nearer steps candidate step

-- | Whether the first place is nearer the middle of the steps than the
-- | second, or as near and above it.
nearer ∷ Int → Int → Int → Boolean
nearer steps one other = nearness steps one < nearness steps other

-- | How far the place lies from the middle of the steps, in half steps,
-- | and then the place itself, so that the upper of two as near is less.
nearness ∷ Int → Int → Tuple Int Int
nearness steps place = Tuple (absolute (2 * place - steps)) place
  where
  absolute value = if value < 0 then negate value else value

-- | The oracle's descender faults of the slant, its word, and the leg
-- | and connector moved the given steps down the slant.
inkFaults ∷ TextMetrics → Units → Found → Int → Array String
inkFaults metrics textGap found shift =
  Array.filter (contains (Pattern "descender"))
    (clearanceFaults metrics textGap reduced)
  where
  reduced =
    { bounds: found.drawing.bounds
    , primitives:
        [ SegmentPrimitive found.slant
        , SegmentPrimitive (movedBy shift found.connector)
        , SegmentPrimitive (movedBy shift found.leg)
        , LabelPrimitive found.word
        ]
    }

-- | The segment moved the given whole steps of (33, 56).
movedBy ∷ Int → Segment → Segment
movedBy steps segment = segment
  { from = displace segment.from offset, to = displace segment.to offset }
  where
  offset = Offset { x: fromInt (33 * steps), y: fromInt (56 * steps) }

-- | The whole steps of (33, 56) from the first point to the second.
stepsFrom ∷ Point → Point → Int
stepsFrom from to =
  fromMaybe 0 (BigInt.toInt ((x to - x from) / BigInt.fromInt 33))
