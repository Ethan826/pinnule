-- | How deep the line holding a relative clause's port hangs (P3-T02b
-- | correction 3, F1). The port's line runs on to the right until the
-- | port's upward ray clears the clause (R2-1); a phrase's horizontal
-- | that holds the port, with something hung to its right that reaches
-- | its depth ("with Mary" after "to whom"), could only run on across it,
-- | since the ray must clear the clause's baseline above all of it. So
-- | the clause's level is measured again with the phrase holding the
-- | port hung beneath the lowest point of what the run met, as a
-- | coordination hangs a phrase below all to its right (P2-T04b ruling
-- | 4), until the run meets nothing: the floor rises with each measuring,
-- | and a measuring that would not lower it further is left to the run's
-- | own refusal (`Features.Layout.PortRun`). A phrase a coordination
-- | hangs from a step it chose keeps that step. These are the design's
-- | rules, with no published source of their own.
module Features.Layout.PortFloor
  ( portBelow
  , lowestMet
  , deeperFloor
  , clausePort
  , holdsPort
  , PortRequest
  , initialRequest
  ) where

import Prelude

import Domain.Slope (cornerScale)

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Clip (roundedUp)
import Domain.Diagram
  ( Baseline
  , Conjunct
  , Fork
  , Part(..)
  , PhraseBranch
  , Port(..)
  )
import Domain.Extent (CornerPoint)
import Domain.Geometry (Units, fromBigInt)
import Features.Layout.Lowering (Lowering(..))
import JS.BigInt as BigInt

-- | The depth and width requested when a relative clause is measured.
type PortRequest = { floor ∷ Maybe Units, width ∷ Units }

initialRequest ∷ PortRequest
initialRequest = { floor: Nothing, width: mempty }

-- | The lowering a phrase is hung with: beneath the floor, if one is set
-- | and the phrase's object holds its clause's port; as asked otherwise.
portBelow ∷ Maybe Units → PhraseBranch → Maybe Lowering → Maybe Lowering
portBelow floor phrase below
  | holdsPort phrase.object = maybe below (beneath below) floor
  | otherwise = below

-- | The lowest point of the shapes given, in whole units rounded down
-- | the page, if there are any.
lowestMet ∷ Array (Array CornerPoint) → Maybe Units
lowestMet shapes = map toUnits
  (maximum (Array.concatMap (map _.y) shapes))
  where
  toUnits corner = fromBigInt
    ( roundedUp (BigInt.fromInt cornerScale)
        { numerator: corner, denominator: one }
    )

-- | The floor a run that met shapes as low as given asks for, if it
-- | lies below the floor already set.
deeperFloor ∷ Maybe Units → Maybe Units → Maybe Units
deeperFloor floor met = met >>= deeperThanSet
  where
  deeperThanSet depth
    | maybe true (_ < depth) floor = Just depth
    | otherwise = Nothing

-- | Where a relative clause's port is drawn: by a leg from its subject's
-- | relative possessive's slant, or at the top of its verb's relative
-- | adverb's slant (P3-T02c rulings 4 and 5), each on its own stretch of
-- | the clause's line; at a line's end otherwise.
clausePort ∷ Baseline → Port
clausePort baseline =
  fromMaybe LineEnd (Array.find drawnApart (Array.mapMaybe plainPort parts))
  where
  parts = Array.cons baseline.first (map _.slot (Array.take 1 baseline.rest))
  drawnApart port = port == SlantMiddle || isRaised port

-- | Whether the part's own stretch, or a conjunct's, holds the port.
holdsPort ∷ Part → Boolean
holdsPort part = case part of
  Plain slot → slot.port == LineEnd
  Forked fork → Array.any conjunctHolds (conjunctsOf fork)

-- | A lowering asked for, joined with the floor: beneath the lower of
-- | the two depths; a step a coordination chose is kept.
beneath ∷ Maybe Lowering → Units → Maybe Lowering
beneath below depth = Just (maybe (Beneath depth) (joinedWith depth) below)

-- | The lowering, beneath the depth too.
joinedWith ∷ Units → Lowering → Lowering
joinedWith depth lowering = case lowering of
  Beneath other → Beneath (max other depth)
  FromStep steps → FromStep steps

plainPort ∷ Part → Maybe Port
plainPort part = case part of
  Plain slot → Just slot.port
  Forked _ → Nothing

isRaised ∷ Port → Boolean
isRaised port = case port of
  RaisedSlant _ → true
  _ → false

-- | A fork's conjuncts in order.
conjunctsOf ∷ Fork → Array Conjunct
conjunctsOf fork =
  Array.cons fork.first (map _.conjunct (NonEmptyArray.toArray fork.rest))

conjunctHolds ∷ Conjunct → Boolean
conjunctHolds conjunct =
  conjunct.first.port == LineEnd
    || Array.any (holdsPort <<< _.slot) conjunct.rest
