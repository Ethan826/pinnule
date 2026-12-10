-- | Where a prepositional phrase's horizontal leaves its slant (P2-T03
-- | ruling 3): the junction, a whole number k of steps of (3, 4) down the
-- | slant, so that it stays on the lattice. It is the first step at
-- | which the slant carries the whole of the preposition's word, its
-- | length reaching the end of the word along it and an em / 16 beyond
-- | (review round 4, F3), 5 k ≥ 5 (word's steps) + advance + em / 16,
-- | and at which, as drawn with the junction there (review round 3, F1),
-- |
-- | - the preposition's text box clears the horizontal, and the mitered
-- |   corner where the slant, ending at the junction, turns into it
-- |   (owner ruling R6), by an em / 16 plus the box's angle allowance;
-- | - it clears the object's words by the same;
-- | - the slant as drawn, from its attachment to its end, clears the
-- |   words by an em / 16, the hair text keeps from a stroke (T04b ruling 1);
-- |
-- | each decided along a separating axis (`Features.Layout.Clearance`,
-- | `clearBeyond`). What is drawn at a step, the horizontal's end, which
-- | the object's branches and its fit to the right decide, the words'
-- | start and the slant's end, is measured by the caller
-- | (`Features.Layout.Phrase`) with the junction at that step, and the
-- | search (`Features.Layout.JunctionSearch`) checks its candidates
-- | against what is drawn there (review round 4, F2: the object measured
-- | at `firstTried`, moved to the others, then again exactly at the step
-- | found, `junctionPartsAt`, which keeps the floor).
-- |
-- | The search starts from the least drawing, the horizontal as long as
-- | the inset, the words and the padding after them, and goes no further
-- | than the step at which every text box lies its margin above the line:
-- | there the preposition's box clears the horizontal, its corner and the
-- | words along the upright axis, and the slant clears the words across
-- | it, whatever the horizontal's length and the words' shift.
module Features.Layout.Junction
  ( JunctionInput
  , Drawn
  , Measured
  , junctionParts
  , junctionPartsAt
  , firstTried
  , takesStep
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import Data.Either (Either)
import Domain.Diagram (Role)
import Domain.Extent (TenthPoint)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , divideRoundingUp
  , fromInt
  , maxCorner
  , negateUnits
  , times
  )
import Domain.Primitive (strokeWidth)
import Features.Layout.Clearance (clearBeyond)
import Features.Layout.JunctionSearch
  ( Probe
  , Range
  , firstCandidate
  , onward
  , searched
  )
import Features.Layout.ObjectInset (objectInset)
import Features.Layout.Slant (wordBoxAt, wordPolygonAt, wordSteps)
import Features.Layout.StrokePolygon
  ( levelJoinPolygon
  , levelPolygon
  , slantPolygon
  )
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  )
import Features.Layout.TextBox
  ( TextSize
  , angleAllowance
  , levelTextPolygon
  , slopeFall
  , slopeLength
  , slopeRun
  )

-- | What decides a junction: where the slant attaches, the role its lines
-- | are drawn in, the sizes of the preposition and of the object's words,
-- | and the least step the junction may take.
type JunctionInput =
  { attachment ∷ Point
  , role ∷ Role
  , preposition ∷ TextSize
  , object ∷ TextSize
  , floor ∷ Units
  }

-- | What is drawn with the junction at a step: the step, the junction,
-- | where the slant ends (the junction unless it runs on), where the
-- | horizontal ends, and how far right of the junction the words start.
type Drawn =
  { steps ∷ Units
  , junction ∷ Point
  , slantEnd ∷ Point
  , end ∷ Point
  , wordsAt ∷ Units
  }

-- | How the caller measures the phrase with its junction at a step, and
-- | what the parts measured draw.
type Measured e a = { measuredAt ∷ Units → Either e a, drawnOf ∷ a → Drawn }

-- | The parts measured with the junction at its step, or the first
-- | failure to measure the phrase at a step the search tries.
junctionParts ∷ ∀ e a. Style → JunctionInput → Measured e a → Either e a
junctionParts style input measured =
  searched (probeOf style input measured) (startingRange style input)

-- | The parts at the step given, or at the least step if later (P2-T04
-- | review round 2, F1), if every margin holds there as drawn, otherwise
-- | at the first step after it at which they do.
junctionPartsAt
  ∷ ∀ e a. Style → JunctionInput → Measured e a → Units → Either e a
junctionPartsAt style input measured steps =
  onward (probeOf style input measured) (max steps (leastStep style input))

-- | The step at which the search first measures the phrase.
firstTried ∷ Style → JunctionInput → Units
firstTried style input = firstCandidate (startingRange style input)

-- | Whether the search takes the least step, the one given, whatever a
-- | phrase with no adverb of its own draws there: every text box lies its
-- | margin above the line, and the least drawing clears the slant.
takesStep ∷ Style → JunctionInput → Units → Boolean
takesStep style input steps = leastStep style input == steps
  && steps >= lowestBound style input
  && clearAt style input (leastDrawn style input steps)

-- | How the search measures the phrase at a step and checks the margins
-- | against what it draws there, or against that moved to another step.
probeOf ∷ ∀ e a. Style → JunctionInput → Measured e a → Probe e a
probeOf style input measured =
  { measuredAt: measured.measuredAt, clear, modelOf }
  where
  holds = clearAt style input
  clear parts = holds (measured.drawnOf parts)
  modelOf parts steps = holds (movedTo (measured.drawnOf parts) steps)

-- | The steps from the first that carries the preposition's word to the
-- | one at which every margin holds whatever is drawn, nothing measured
-- | yet, and the least drawing as the model.
startingRange ∷ ∀ a. Style → JunctionInput → Range a
startingRange style input =
  { low: leastStep style input
  , top: max (leastStep style input) (lowestBound style input)
  , known: Nothing
  , model: clearAt style input <<< leastDrawn style input
  }

-- | The first step that carries the word, no higher than the floor.
leastStep ∷ Style → JunctionInput → Units
leastStep style input = max (carryingSteps style input) input.floor

-- | The least step at which the slant runs an em / 16 past the end of
-- | the preposition's word: 5 k ≥ 5 (word's steps) + advance + em / 16.
carryingSteps ∷ Style → JunctionInput → Units
carryingSteps style input = wordSteps style <> divideRoundingUp
  (input.preposition.advance <> sixteenthOfEm (settingsOf style))
  slopeLength

-- | The least the phrase can draw with the junction at a step: the
-- | slant ending there, the words after the inset, and the horizontal as
-- | long as the inset, the words and the padding after them.
leastDrawn ∷ Style → JunctionInput → Units → Drawn
leastDrawn style input steps =
  { steps
  , junction
  , slantEnd: junction
  , end: displace junction (Offset { x: reach, y: fromInt 0 })
  , wordsAt: inset
  }
  where
  junction = displace input.attachment (stepsDown steps)
  inset = objectInset style input.role
  reach = inset <> input.object.advance <> (settingsOf style).wordPadding

-- | What is drawn at one step, moved down the slant to another.
movedTo ∷ Drawn → Units → Drawn
movedTo drawn steps = drawn
  { steps = steps
  , junction = moved drawn.junction
  , slantEnd = moved drawn.slantEnd
  , end = moved drawn.end
  }
  where
  moved point = displace point (stepsDown (steps <> negateUnits drawn.steps))

-- | Whether every margin holds as drawn: the preposition's box from the
-- | horizontal, its corner if any and the words; the slant from the words.
clearAt ∷ Style → JunctionInput → Drawn → Boolean
clearAt style input drawn =
  clearBeyond textMargin box (levelPolygon horizontal)
    && clearBeyond textMargin box corner
    && clearBeyond textMargin box words
    && clearBeyond hair (slantPolygon slant) words
  where
  hair = sixteenthOfEm (settingsOf style)
  textMargin = hair <> angleAllowance input.preposition
  box = wordPolygonAt style input.attachment input.preposition
  stroke = strokeFor style input.role
  horizontal = { from: drawn.junction, to: drawn.end, stroke }
  slant = { from: input.attachment, to: drawn.slantEnd, stroke }
  corner
    | drawn.slantEnd == drawn.junction = levelJoinPolygon drawn.junction stroke
    | otherwise = []
  words = wordsAt style input drawn

-- | The exact box of the object's words, standing on the horizontal the
-- | distance given right of the junction.
wordsAt ∷ Style → JunctionInput → Drawn → Array TenthPoint
wordsAt style input drawn = levelTextPolygon input.object start
  where
  start = displace drawn.junction offset
  offset = Offset
    { x: drawn.wordsAt, y: negateUnits (settingsOf style).textGap }

-- | The step at which the preposition's box, grown by its allowance,
-- | lies an em / 16 above both the line's top and the words' top: then
-- | both clear it along the upright axis.
lowestBound ∷ Style → JunctionInput → Units
lowestBound style input = divideRoundingUp depth slopeFall
  where
  settings = settingsOf style
  box = wordBoxAt style input.attachment input.preposition
  boxBottom = yOf (maxCorner box)
  depth = boxBottom <> negateUnits (yOf input.attachment)
    <> sixteenthOfEm settings
    <> settings.textGap
    <> (fontOf style).ascent
    <> strokeWidth (strokeFor style input.role)

stepsDown ∷ Units → Offset
stepsDown steps = Offset { x: times slopeRun steps, y: times slopeFall steps }

yOf ∷ Point → Units
yOf (Point point) = point.y
