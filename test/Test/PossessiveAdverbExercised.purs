-- | Whether a drawing of one of P3-T02c's generated forms shows the
-- | geometry the form is there for (ruling 6; correction 1, F4), read from
-- | its primitives alone: a "whose" leg, the foot of the slant it
-- | reaches, and a phrase's horizontal below that foot; the "whose"
-- | clause anchored no higher than another connector's port, or on a fork
-- | conjunct's line; a
-- | "where" slant continuing its connector, with a slant leaving the
-- | clause's line after it, a fork's upper tine meeting that line before
-- | it, an object divider or a complement divider after it, a nested
-- | clause anchored on that line before it, or both an adverb's slant
-- | and a phrase's leaving that line after it.
module Test.PossessiveAdverbExercised (exercises) where

import Prelude

import Data.Array as Array
import Domain.Primitive
  ( Drawing
  , Pattern(..)
  , Primitive(..)
  , Segment
  , strokePattern
  )
import Domain.Geometry (Point)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingShapes (segmentsOf)
import Test.ForkReading (closingArms)
import Test.PossessiveDrawn (legOf, slantOf)
import Test.RelativeConnectors (connectorsOf)
import Test.RelativeDrawn (x, y)

-- | A connector and the foot it leads to: a "whose" slant's, by its leg,
-- | or a "where" slant's, by the slant continuing it.
type Footed = { connector ∷ Segment, foot ∷ Point }

-- | Whether the drawing of the form named shows its geometry; a form not
-- | of P3-T02c's, never.
exercises ∷ String → Drawing → Boolean
exercises form drawing = case form of
  "whose" → any whose (phraseBelow drawing)
  "whose, nested" → any whose (anchoredBelowAnother drawing)
  "whose, conjunct" → any whose (onConjunct drawing)
  "where" → any raised (slantAfter drawing)
  "where, compound subject" → any raised (tineBefore drawing)
  "where, object" → any raised (dividerAfter isUpright drawing)
  "where, complement" → any raised (dividerAfter isLeaning drawing)
  "where, nested in its subject" → any raised (anchoredBefore drawing)
  "where, adverb and phrase" → any raised (adverbAndPhraseAfter drawing)
  _ → false
  where
  any found holds = Array.any holds (found drawing)

-- | Each connector with a "whose" leg, and the foot of the slant the leg
-- | reaches.
whose ∷ Drawing → Array Footed
whose drawing = Array.mapMaybe footed (connectorsOf drawing)
  where
  footed connector = do
    leg ← legOf drawing connector
    slant ← slantOf drawing leg
    pure { connector, foot: slant.to }

-- | Each connector continued by a solid slant along (33, 56), and its foot.
raised ∷ Drawing → Array Footed
raised drawing = Array.mapMaybe footed (connectorsOf drawing)
  where
  footed connector = map ({ connector, foot: _ } <<< _.to)
    (Array.find (continuing connector) (solidSegments drawing))
  continuing connector segment = segment.from == connector.to
    && alongSlant segment

-- | A phrase's horizontal, a level solid stroke, below the foot.
phraseBelow ∷ Drawing → Footed → Boolean
phraseBelow drawing footed = Array.any lower (solidSegments drawing)
  where
  lower segment = isLevel segment && y segment.from > y footed.foot

-- | The connector's anchor no higher than another connector's port: its
-- | clause hangs in a clause, from the line holding that port or below.
anchoredBelowAnother ∷ Drawing → Footed → Boolean
anchoredBelowAnother drawing footed = Array.any below (connectorsOf drawing)
  where
  below other = other /= footed.connector
    && y footed.connector.from >= y other.to

-- | The connector's anchor on a fork conjunct's level stroke.
onConjunct ∷ Drawing → Footed → Boolean
onConjunct drawing footed = Array.any holding drawing.primitives
  || Array.any underArm (closingArms drawing)
  where
  anchor = footed.connector.from
  holding primitive = case primitive of
    CornerPrimitive corner → holds corner
    _ → false
  holds corner = y corner.from == y corner.corner
    && y anchor == y corner.from
    && within (x corner.from) (x corner.corner) (x anchor)
  underArm arm = Array.any (onLine arm) (solidSegments drawing)
  onLine arm segment = isLevel segment && segment.to == arm.from
    && y anchor == y segment.from
    && within (x segment.from) (x segment.to) (x anchor)

-- | A slant leaving the clause's line, down along (33, 56), right of the
-- | foot: an adverb's or a phrase's on the verb.
slantAfter ∷ Drawing → Footed → Boolean
slantAfter drawing footed = Array.any after (solidSegments drawing)
  where
  after segment = y segment.from == y footed.foot
    && x segment.from > x footed.foot
    && alongSlant segment

-- | Both an adverb's slant and a phrase's leaving the clause's line right
-- | of the foot (correction 4, F4): an adverb's is a stroke of its own,
-- | down along (33, 56); a phrase's horizontal starts on its slant.
-- | One slant alone, of either kind, does not show it.
adverbAndPhraseAfter ∷ Drawing → Footed → Boolean
adverbAndPhraseAfter drawing footed =
  Array.any (not <<< hasHorizontal) slants && Array.any hasHorizontal slants
  where
  strokes = solidSegments drawing
  slants = Array.filter leavesSlanted strokes
  leaves from = y from == y footed.foot && x from > x footed.foot
  leavesSlanted segment = leaves segment.from && alongSlant segment
  hasHorizontal slant = Array.any (joins slant) strokes
  joins slant line = isLevel line
    && slantBetween slant.from line.from
    && y line.from <= y slant.to
    && x line.to > x line.from

-- | A fork's upper tine meeting the clause's line left of the foot.
tineBefore ∷ Drawing → Footed → Boolean
tineBefore drawing footed = Array.any tine drawing.primitives
  || Array.any lightArmBefore (closingArms drawing)
  where
  tine primitive = case primitive of
    CornerPrimitive corner → meetsBefore corner
    _ → false
  meetsBefore corner = y corner.corner < y footed.foot
    && y corner.to == y footed.foot
    && x corner.to < x footed.foot
  lightArmBefore arm = y arm.from < y footed.foot
    && y arm.to == y footed.foot
    && x arm.to < x footed.foot

-- | A divider of the kind given standing on the clause's line right of
-- | the foot, rising from it.
dividerAfter ∷ (Segment → Boolean) → Drawing → Footed → Boolean
dividerAfter kind drawing footed = Array.any standing (solidSegments drawing)
  where
  standing segment = kind segment
    && lowerY segment == y footed.foot
    && upperY segment < y footed.foot
    && min (x segment.from) (x segment.to) > x footed.foot

-- | A nested clause's connector anchored on the clause's line left of
-- | the foot: a clause on the clause's subject.
anchoredBefore ∷ Drawing → Footed → Boolean
anchoredBefore drawing footed = Array.any before (connectorsOf drawing)
  where
  before other = other /= footed.connector
    && y other.from == y footed.foot
    && x other.from < x footed.foot

solidSegments ∷ Drawing → Array Segment
solidSegments drawing = Array.filter solid
  (Array.concatMap segmentsOf drawing.primitives)
  where
  solid segment = strokePattern segment.stroke == Solid

-- | Whether the segment runs down and right along (33, 56).
alongSlant ∷ Segment → Boolean
alongSlant segment = slantBetween segment.from segment.to

-- | Whether the second point lies down and right of the first along
-- | (33, 56).
slantBetween ∷ Point → Point → Boolean
slantBetween from to = dx > zero
  && dx * BigInt.fromInt 56 == dy * BigInt.fromInt 33
  where
  dx = x to - x from
  dy = y to - y from

isLevel ∷ Segment → Boolean
isLevel segment = y segment.from == y segment.to
  && x segment.from /= x segment.to

isUpright ∷ Segment → Boolean
isUpright segment = x segment.from == x segment.to
  && y segment.from /= y segment.to

-- | Along (48, 55) either way: a complement divider's lean, rising from
-- | the line back toward the verb.
isLeaning ∷ Segment → Boolean
isLeaning segment = dx /= zero
  && dx * BigInt.fromInt 55 == dy * BigInt.fromInt 48
  where
  dx = x segment.to - x segment.from
  dy = y segment.to - y segment.from

lowerY ∷ Segment → BigInt
lowerY segment = max (y segment.from) (y segment.to)

upperY ∷ Segment → BigInt
upperY segment = min (y segment.from) (y segment.to)

within ∷ BigInt → BigInt → BigInt → Boolean
within one other value = min one other <= value && value <= max one other
