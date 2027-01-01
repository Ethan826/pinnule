-- | Where a phrase's object stands on its horizontal once its parts are
-- | measured at its junction (`Features.Layout.PhraseParts`). Kennedy's
-- | fit ("Drawing Trees", 1996) puts the object clear of the slant and
-- | its dependents, including their rays and shelves. This supplies the
-- | floor for centering a plain object's words and modifiers
-- | (`ObjectCenter`). Forks and compound appositives keep the original
-- | placement, extended where the figure requires (G4a ruling 10).
-- |
-- | Beside a fork or a compound appositive the object also clears the
-- | preposition's word, and the caller says where that word stands: the
-- | junction's search checks it where it stood before G4e, the drawing
-- | where it is drawn (`Features.Layout.PrepositionPlace`).
module Features.Layout.PhraseFit
  ( Parts
  , PhraseAdverb
  , centeredAt
  , exceptionalShift
  , objectEnd
  , leastObjectShift
  , lineOf
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..), isJust, maybe)
import Domain.Diagram (Part(..), PhraseBranch, Port(..), Role)
import Domain.Diagram.Appositive (compoundOf)
import Domain.Extent (CornerPoint, Extent, merge)
import Domain.Fragment (Fragment)
import Domain.Geometry
  ( Offset(..)
  , Point
  , Units
  , displace
  , fromInt
  , negateUnits
  )
import Domain.Reserve (Reserving, fitClear, sideOf)
import Features.Layout.AdverbPlacing (Figure)
import Features.Layout.Hanging (Hanging, Hung)
import Features.Layout.ObjectCenter
  ( Position
  , centerableSlot
  , movedPosition
  , positionOn
  )
import Features.Layout.ObjectInset (objectInset)
import Features.Layout.PhraseLine
  ( Line
  , slantExtent
  , slantShapes
  , stepsFrom
  , tailSteps
  )
import Features.Layout.Receiving (receivingShift, receivingWidth)
import Features.Layout.Slot (SlotParts, branchesExtent)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)
import Features.Layout.TextBox (TextSize)

-- | What the phrase is drawn from, once each part is measured.
type Parts =
  { hanging ∷ Hanging
  , phrase ∷ PhraseBranch
  , size ∷ TextSize
  , steps ∷ Units
  , ofPreposition ∷ Hung
  , ofPhrase ∷ Maybe PhraseAdverb
  , object ∷ SlotParts
  , descenders ∷ Array (Array CornerPoint)
  , portWidth ∷ Units
  }

type PhraseAdverb =
  { figure ∷ Figure, adverb ∷ Fragment, objectMove ∷ Units }

-- | Where a plain object's words and branches stand, beside the word
-- | given, if it is centered.
centeredAt ∷ Style → Fragment → Parts → Maybe Position
centeredAt style word parts = positioned <$> centerableSlot parts.phrase
  where
  positioned slot = movedPosition (figureMove parts)
    ( positionOn style (width slot.port) parts.object parts.descenders
        { words: floor, branches: max floor receiving }
    )
  floor = objectShift style word parts
  receiving = maybe floor (shiftFor style parts <<< _.figure)
    parts.ofPhrase
  width port = max receivingStretch
    (if port == LineEnd then parts.portWidth else mempty)
  receivingStretch = receivingWidth style parts.object
    (map _.figure parts.ofPhrase)

-- | How far right an object that is not centered moves, beside the word
-- | given.
exceptionalShift ∷ Style → Fragment → Parts → Units
exceptionalShift style word parts = objectShift style word parts
  <> figureMove parts

-- | Where the horizontal ends: at the end of the object's stretch, moved
-- | right by the object's shift beside the word given.
objectEnd ∷ Style → Fragment → Parts → Point
objectEnd style word parts = displace parts.object.fragment.anchors.right
  (Offset { x: exceptionalShift style word parts, y: fromInt 0 })

-- | The least the object of a phrase drawn in the role moves right: what
-- | its inset adds to the word padding.
leastObjectShift ∷ Style → Role → Units
leastObjectShift style role =
  objectInset style role <> negateUnits (settingsOf style).wordPadding

-- | The slant and the horizontal, the horizontal ending at the point.
lineOf ∷ Style → Parts → Point → Line
lineOf style parts end =
  { attachment
  , junction: stepsFrom attachment parts.steps
  , slantEnd: stepsFrom attachment (parts.steps <> tailSteps style)
  , end
  }
  where
  attachment = parts.hanging.attachment

figureMove ∷ Parts → Units
figureMove parts = maybe mempty _.objectMove parts.ofPhrase

objectShift ∷ Style → Fragment → Parts → Units
objectShift style word parts = maybe fitWithInset (max fitWithInset)
  receiving
  where
  settings = settingsOf style
  inset = leastObjectShift style parts.hanging.role
  fitted = fitClear (sixteenthOfEm settings) (slantSide style word parts)
    (reservedOf parts.object)
  fitWithInset = maybe inset (max inset) fitted
  receiving = case centerableSlot parts.phrase of
    Just _ → Nothing
    Nothing → exceptionalReceiving
  exceptionalReceiving = map (shiftFor style parts <<< _.figure)
    parts.ofPhrase

slantSide
  ∷ Style → Fragment → Parts → Record (Reserving (extent ∷ Extent))
slantSide style word parts = withStroke (sideOf hungFromSlant hung)
  where
  hung = parts.ofPreposition.fragments <> prepositionBesideFork word parts
    <> Array.fromFoldable (map _.adverb parts.ofPhrase)
  line = lineOf style parts parts.object.fragment.anchors.right
  stroke = slantExtent style parts.hanging.role line
  hungFromSlant = foldl merge stroke (map _.extent hung)
  withStroke side = side
    { shapes = slantShapes style parts.hanging.role line <> side.shapes }

-- | The branches' extent and shapes, and the object's rays and shelf.
reservedOf ∷ SlotParts → Record (Reserving (extent ∷ Extent))
reservedOf object = (sideOf (branchesExtent object) object.branches)
  { rays = object.fragment.rays, shelf = object.fragment.shelf }

-- | The preposition's word, which a compound object's upper conjuncts,
-- | rising beside the slant, must clear as they clear the slant (P2-T04
-- | ruling 4), as must a compound appositive's on the object (P2-T05b);
-- | none beside any other slot, whose words stand on the horizontal.
prepositionBesideFork ∷ Fragment → Parts → Array Fragment
prepositionBesideFork word parts = case parts.phrase.object of
  Plain slot
    | isJust (compoundOf slot) → [ word ]
    | otherwise → []
  Forked _ → [ word ]

shiftFor ∷ Style → Parts → Figure → Units
shiftFor style parts = receivingShift style parts.phrase parts.object
