-- | What a phrase's junction search starts from and keeps as it goes
-- | (`Features.Layout.Phrase`): the junction's input, and the object
-- | (review round 4, F2), measured once with its line at the step the
-- | search tries first (`Features.Layout.Junction`, `firstTried`) and
-- | moved down the slant to each other step it tries, lowered with its
-- | extents built anew from its shapes in the bands they then occupy
-- | (P2-T03 ruling 5, `Domain.Fragment`, `lower`).
-- |
-- | That measuring is `Rough`: a phrase nested in the object is measured
-- | the same way, once. A slot's fits are taken in bands fixed to the
-- | page, so an object moved down may stand a few units from where it
-- | would be measured; drawing `Exact`ly, the phrase measures its object
-- | once more, in place at the step the search found, and each phrase
-- | nested in it in place at the step its own rough search found, which
-- | the rough object records (`Domain.Fragment`, `junctions`), going on
-- | down from there only where a margin fails as drawn. Every phrase is
-- | so measured once roughly and once exactly, whatever its depth.
module Features.Layout.PhraseObject
  ( Precision(..)
  , Settled
  , MeasuredObject
  , junctionOf
  , objectAt
  , phraseName
  , branchPrecisions
  , precisionAt
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl, sum)
import Data.Maybe (fromMaybe, maybe)
import Domain.Diagram (Branch(..), PhraseBranch)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , fromInt
  , negateUnits
  , times
  )
import Features.Layout.Hanging (Hanging, Hung)
import Features.Layout.Junction (JunctionInput)
import Features.Layout.Leg (legStepsBelow)
import Features.Layout.PhraseLine (stepsPast)
import Features.Layout.Slot (SlotParts, movedSlot, slotText)
import Features.Layout.Style (Style)
import Features.Layout.TextBox (TextSize, slopeFall, slopeRun)

-- | How a phrase is measured: its object once and moved to each step
-- | tried, or in place at the step found, given in tree order for it and
-- | the phrases nested in it where a rough measuring has found them, or
-- | otherwise found first by such a measuring.
data Precision = Rough | Exact (Array Units)

-- | What the junction's step is decided from: where the phrase hangs,
-- | the phrase, its preposition's size and the preposition's adverbs.
type Settled r =
  { hanging ∷ Hanging
  , phrase ∷ PhraseBranch
  , size ∷ TextSize
  , ofPreposition ∷ Hung
  | r
  }

-- | The object, measured with the junction `steps` down the slant.
type MeasuredObject = { steps ∷ Units, parts ∷ SlotParts }

-- | What decides the junction's step; it lies past the slant extension
-- | below the last leg of the preposition's adverbs, so that the slant
-- | ends there, and below all they hang when the whole phrase has adverbs
-- | (R2 a).
junctionOf ∷ ∀ r. Style → Settled r → TextSize → JunctionInput
junctionOf style settled objectSize =
  { attachment: hanging.attachment
  , role: hanging.role
  , preposition: settled.size
  , object: objectSize
  , floor: max pastAdverbs (if modified then belowPreposition else none)
  }
  where
  hanging = settled.hanging
  none = fromInt 0
  modified = not (Array.null settled.phrase.phraseDependents)
  pastAdverbs = maybe none (stepsPast style) settled.ofPreposition.lastSteps
  belowPreposition = maybe none belowAdverbs settled.ofPreposition.bottom
  top = yOf hanging.attachment
  belowAdverbs = legStepsBelow style hanging.support hanging.role top

-- | The object with the junction `steps` down the slant: as measured at
-- | its own step, otherwise moved there.
objectAt ∷ Style → MeasuredObject → Units → SlotParts
objectAt style object steps =
  if steps == object.steps then object.parts
  else movedSlot style (stepsDown distance) object.parts
  where
  distance = steps <> negateUnits object.steps

-- | The phrase as the user wrote it: its preposition and its object's
-- | words.
phraseName ∷ PhraseBranch → String
phraseName phrase = phrase.preposition <> " " <> slotText phrase.object

-- | The precision for each branch of a slot: rough for all, or each
-- | branch's share of the steps given, in tree order, a branch taking
-- | one for each phrase it draws.
branchPrecisions ∷ Precision → Array Branch → Array Precision
branchPrecisions precision branches = case precision of
  Rough → map (const Rough) branches
  Exact steps → exactShares steps branches

-- | The precision of the branch at the index given, exact with no steps
-- | where there is none.
precisionAt ∷ Array Precision → Int → Precision
precisionAt precisions index =
  fromMaybe (Exact []) (Array.index precisions index)

-- | Each branch exact at its share of the steps given.
exactShares ∷ Array Units → Array Branch → Array Precision
exactShares steps branches =
  map Exact (sharesOf steps (map phraseCount branches))

-- | How many phrases a branch draws, itself included, in the order their
-- | junctions are recorded: a phrase, then those in its object.
phraseCount ∷ Branch → Int
phraseCount branch = case branch of
  Slant slant → countIn slant.dependents
  Phrase phrase → withPhraseItself (countIn phrase.object.branches)

-- | How many phrases the branches draw.
countIn ∷ Array Branch → Int
countIn branches = sum (map phraseCount branches)

withPhraseItself ∷ Int → Int
withPhraseItself count = count + 1

-- | The steps cut into consecutive shares of the sizes given.
sharesOf ∷ Array Units → Array Int → Array (Array Units)
sharesOf steps sizes = (foldl cut { rest: steps, shares: [] } sizes).shares
  where
  cut so size =
    { rest: Array.drop size so.rest
    , shares: Array.snoc so.shares (Array.take size so.rest)
    }

-- | `steps` steps of (3, 4).
stepsDown ∷ Units → Offset
stepsDown steps = Offset { x: times slopeRun steps, y: times slopeFall steps }

yOf ∷ Point → Units
yOf (Point point) = point.y
