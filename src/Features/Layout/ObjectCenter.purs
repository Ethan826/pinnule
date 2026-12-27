-- | Center a phrase object's words and its group of modifier attachments
-- | on the horizontal leaving the preposition (G2c ruling 2). A group
-- | that must move to clear a descender moves to the nearer side (G4c
-- | ruling 2). Whole-phrase adverbs use the same centering (G4a ruling 5).
module Features.Layout.ObjectCenter
  ( Position
  , centerableSlot
  , positionOn
  , wordsBegin
  , centeredObject
  , movedPosition
  , relativeGroupShift
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), isNothing, maybe)
import Data.Foldable (foldl)
import Domain.Diagram (Part(..), PhraseBranch, Slot)
import Domain.Diagram.Appositive (compoundOf)
import Domain.Extent (CornerPoint)
import Domain.Fragment (Anchors, Fragment, overlayAll, shift)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , boxOf
  , displace
  , divideRoundingUp
  , divideRoundingDown
  , maxCorner
  , minCorner
  , negateUnits
  , times
  )
import Domain.Translation (translatePrimitive)
import Features.Layout.NearerSide (nearestShift)
import Features.Layout.SlotParts (SlotParts)
import Features.Layout.Style
  ( Style
  , hundredths
  , settingsOf
  , sixteenthOfEm
  , tallLetterOf
  )

type Position = { words ∷ Units, branches ∷ Units, end ∷ Point }

type Stretch = { first ∷ Units, last ∷ Units }

-- | G2c ruling 2. The first and last attachments' minimum end insets
-- | in hundredths of a tall letter.
leadingInset ∷ Int
leadingInset = 70

trailingInset ∷ Int
trailingInset = 64

-- | A plain object that can be centered (G2c rulings 5 and 7).
centerableSlot ∷ PhraseBranch → Maybe Slot
centerableSlot phrase = case phrase.object of
  Plain slot
    | isNothing (compoundOf slot) →
        Just slot
  _ → Nothing

-- | The least stretch that centers both advances and attachments given
-- | the floor from fitting beside the slant. With whole-unit moves the
-- | group's midpoint can differ by half a unit before descender clearance;
-- | a tie goes right.
positionOn
  ∷ Style
  → Units
  → SlotParts
  → Array (Array CornerPoint)
  → { words ∷ Units, branches ∷ Units }
  → Position
positionOn style width object boxes floor =
  maybe (placed wordFloor mempty) withBranches (attachmentsOf object)
  where
  midpointTwice = twiceWordCenter object
  Point junction = object.fragment.anchors.left
  minimumEnd = junction.x <> width
  wordFloor = max floor.words
    ( divideRoundingDown
        (minimumEnd <> junction.x <> negateUnits midpointTwice)
        2
    )
  placed distance relative =
    { words: distance
    , branches: distance <> relative
    , end: Point
        { x: max minimumEnd
            (midpointTwice <> times 2 distance <> negateUnits junction.x)
        , y: junction.y
        }
    }
  withBranches span = placed distance relative
    where
    relative = relativeShift style object midpointTwice span boxes
    distance = max wordFloor
      ( groupFloor style junction.x floor.branches
          midpointTwice
          span
          relative
      )

wordsBegin ∷ SlotParts → Units
wordsBegin object = (wordsOf object).first

-- | R12: grow both halves of the horizontal by the least extra move,
-- | keeping the words and the group of attachments centered together.
movedPosition ∷ Units → Position → Position
movedPosition distance position = position
  { words = position.words <> distance
  , branches = position.branches <> distance
  , end = displace position.end (along (distance <> distance))
  }

-- | Reassemble the fragments in their original primitive order, with the
-- | words and branches moved by their respective distances.
centeredObject ∷ SlotParts → Position → Fragment
centeredObject object position = assembled
  { primitives = map movedPrimitive object.fragment.primitives
  , bounds = assembled.bounds <> boxOf anchors.left anchors.right
  , junctions = object.fragment.junctions
  }
  where
  words = shift position.words object.words
  movedBranch = shift position.branches
  assembled = overlayAll anchors
    (NonEmptyArray.cons' words (map movedBranch object.branches))
  anchors = movedAnchors object position
  movedPrimitive primitive =
    translatePrimitive (along distance) primitive
    where
    distance =
      if Array.elem primitive object.words.primitives then
        position.words
      else position.branches

-- | G2d ruling 5 uses the same alignment and descender clearance as
-- | G2c, before any port or pending anchor is added to the slot.
relativeGroupShift ∷ Style → SlotParts → Array (Array CornerPoint) → Units
relativeGroupShift style object boxes =
  maybe mempty shifted (attachmentsOf object)
  where
  shifted span = relativeShift style object (twiceWordCenter object) span boxes

-- | Move the modifier group as one, to the clear whole position nearest
-- | the words' center on either side (G4c ruling 2). The relative
-- | position is independent of the final midpoint, since both the words
-- | and the slants move together when the horizontal grows.
relativeShift
  ∷ Style → SlotParts → Units → Stretch → Array (Array CornerPoint) → Units
relativeShift style object midpointTwice span boxes =
  nearestShift clearance primitives aligned
  where
  aligned = midpointTwice <> negateUnits (span.first <> span.last)
  clearance =
    { height: yOf object.fragment.anchors.left
    , margin: sixteenthOfEm (settingsOf style)
    , boxes
    }
  primitives = Array.concatMap _.primitives object.branches

-- | Lower bounds on the words' move imposed by the modifier group. With
-- | word center W + d, group end L + d + r and junction J, the far end
-- | is 2(W + d) - J. Both insets are therefore linear bounds on d.
groupFloor ∷ Style → Units → Units → Units → Stretch → Units → Units
groupFloor style junction floor midpointTwice span relative =
  max (firstFloor <> negateUnits relative) lastFloor
  where
  inset hundredthsOfTallLetter = divideRoundingUp
    (times hundredthsOfTallLetter (tallLetterOf style))
    hundredths
  firstFloor = max floor
    (junction <> inset leadingInset <> negateUnits span.first)
  lastFloor = span.last <> relative <> inset trailingInset
    <> junction
    <> negateUnits midpointTwice

twiceWordCenter ∷ SlotParts → Units
twiceWordCenter object = words.first <> words.last
  where
  words = wordsOf object

wordsOf ∷ SlotParts → Stretch
wordsOf object =
  { first: xOf (minCorner bounds), last: xOf (maxCorner bounds) }
  where
  bounds = object.words.bounds

attachmentsOf ∷ SlotParts → Maybe Stretch
attachmentsOf object = ado
  first ← Array.head positions
  last ← Array.last positions
  in { first: xOf first, last: xOf last }
  where
  positions = object.fragment.anchors.attachments

movedAnchors ∷ SlotParts → Position → Anchors
movedAnchors object position = original
  { right = position.end
  , attachments = attachments
  , marked = { first: onLine first, last: onLine last }
  }
  where
  original = object.fragment.anchors
  move point = displace point (along position.branches)
  attachments = map move original.attachments
  words = wordsOf object
  positions = map xOf attachments
  first = foldl min (words.first <> position.words) positions
  last = foldl max (words.last <> position.words) positions
  onLine x = Point { x, y: yOf original.left }

along ∷ Units → Offset
along x = Offset { x, y: mempty }

xOf ∷ Point → Units
xOf (Point point) = point.x

yOf ∷ Point → Units
yOf (Point point) = point.y
