-- | What a phrase draws once its parts are measured at its junction.
-- | The slant has a tail below the junction (G2c ruling 1, G4a ruling 5).
-- | Kennedy's fit ("Drawing Trees", 1996) puts the object clear of the
-- | slant and its dependents, including their rays and shelves. This
-- | supplies the floor for centering a plain object's words and modifiers
-- | (`ObjectCenter`). Forks and compound appositives keep the original
-- | placement, extended where the figure requires (G4a ruling 10).
module Features.Layout.PhraseParts
  ( Parts
  , PhraseAdverb
  , drawn
  , lineDrawn
  , lineEnds
  , objectDrawn
  , leastObjectShift
  , connectedObject
  , lineOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..), isJust, maybe, maybe')
import Domain.Diagram (Part(..), PhraseBranch, Port(..), Role)
import Domain.Diagram.Appositive (compoundOf)
import Data.Either (Either)
import Domain.Extent (CornerPoint, Extent, merge)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , fromInt
  , negateUnits
  )
import Domain.Reserve (Reserving, fitClear, sideOf)
import Features.Layout.ConnectorLines (pendingSupportedBy)
import Features.Layout.AdverbPlacing (Figure)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Hanging (Hanging, Hung)
import Features.Layout.Junction (Drawn)
import Features.Layout.ObjectCenter
  ( Position
  , centerableSlot
  , centeredObject
  , movedPosition
  , positionOn
  , wordsBegin
  )
import Features.Layout.ObjectConnections (reconnectObject)
import Features.Layout.ObjectInset (objectInset)
import Features.Layout.Receiving (receivingShift, receivingWidth)
import Features.Layout.Reserved (overlayClear, raysClear)
import Features.Layout.PhraseLine
  ( Line
  , lineFragments
  , slantExtent
  , slantShapes
  , stepsFrom
  , tailSteps
  )
import Features.Layout.PrepositionWord (prepositionWord)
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

-- | The placements a ray refusal names.
atJunction ∷ String
atJunction = "a phrase's object at its junction"

offSlant ∷ String
offSlant = "an adverb off its phrase's slant"

-- | Draw the phrase's pieces, checking the rays at both placements
-- | (P3-T02a ruling 3). Record its junction before the nested junctions.
drawn ∷ Style → Parts → Either LayoutFailure Fragment
drawn style parts = do
  placed ← connectedObject style parts
  let
    lines = lineFragments style parts.hanging.role
      (lineOf style parts placed.anchors.right)
  let object = pendingSupportedBy lines placed
  let beforeAdverbs = parts.ofPreposition.fragments <> lines <> [ object ]
  raysClear style atJunction (Array.cons word beforeAdverbs)
  whole ← overlayClear style offSlant word.anchors
    (NonEmptyArray.cons' word (beforeAdverbs <> phraseFragments parts))
  pure (whole { junctions = Array.cons parts.steps object.junctions })
  where
  word = prepositionWord style parts.hanging parts.phrase parts.size
    parts.steps

-- | What the junction is checked against: the junction, the slant's and
-- | the horizontal's ends and where the object's words start.
lineDrawn ∷ Style → Parts → Drawn
lineDrawn style parts =
  { steps: parts.steps
  , junction: ends.junction
  , slantEnd: ends.slantEnd
  , end: ends.end
  , wordsAt: maybe' oldStart movedStart position
  }
  where
  position = centeredAt style parts
  ends = lineOf style parts (maybe' oldEnd _.end position)
  oldEnd _ = objectEnd style parts
  oldStart _ = (settingsOf style).wordPadding <> exceptionalShift style parts
  movedStart found = wordsBegin parts.object <> found.words
    <> negateUnits (xOf ends.junction)

-- | The slant and horizontal as drawn.
lineEnds ∷ Style → Parts → Line
lineEnds style parts = lineOf style parts end
  where
  end = maybe' oldEnd _.end (centeredAt style parts)
  oldEnd _ = objectEnd style parts

objectDrawn ∷ Style → Parts → Fragment
objectDrawn style parts = case centeredAt style parts of
  Just found → centeredObject parts.object found
  Nothing → shiftedObject style parts

-- | The least the object of a phrase drawn in the role moves right: what
-- | its inset adds to the word padding.
leastObjectShift ∷ Style → Role → Units
leastObjectShift style role =
  objectInset style role <> negateUnits (settingsOf style).wordPadding

-- | The object as drawn at the junction, connected again where centered.
connectedObject ∷ Style → Parts → Either LayoutFailure Fragment
connectedObject style parts =
  case parts.phrase.object, centeredAt style parts of
    Plain slot, Just found → reconnectObject style slot.port parts.object found
    _, _ → pure (shiftedObject style parts)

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

shiftedObject ∷ Style → Parts → Fragment
shiftedObject style parts = shift (exceptionalShift style parts)
  parts.object.fragment

centeredAt ∷ Style → Parts → Maybe Position
centeredAt style parts = positioned <$> centerableSlot parts.phrase
  where
  positioned slot = movedPosition (figureMove parts)
    ( positionOn style (width slot.port) parts.object parts.descenders
        { words: floor, branches: max floor receiving }
    )
  floor = objectShift style parts
  receiving = maybe floor (shiftFor style parts <<< _.figure)
    parts.ofPhrase
  width port = max receivingStretch
    (if port == LineEnd then parts.portWidth else mempty)
  receivingStretch = receivingWidth style parts.object
    (map _.figure parts.ofPhrase)

figureMove ∷ Parts → Units
figureMove parts = maybe mempty _.objectMove parts.ofPhrase

exceptionalShift ∷ Style → Parts → Units
exceptionalShift style parts = objectShift style parts <> figureMove parts

-- | Where the horizontal ends: at the end of the object's stretch, moved
-- | right by the object's shift.
objectEnd ∷ Style → Parts → Point
objectEnd style parts = displace parts.object.fragment.anchors.right
  (Offset { x: exceptionalShift style parts, y: fromInt 0 })

objectShift ∷ Style → Parts → Units
objectShift style parts = maybe fitWithInset (max fitWithInset) receiving
  where
  settings = settingsOf style
  inset = leastObjectShift style parts.hanging.role
  fitted = fitClear (sixteenthOfEm settings) (slantSide style parts)
    (reservedOf parts.object)
  fitWithInset = maybe inset (max inset) fitted
  receiving = case centerableSlot parts.phrase of
    Just _ → Nothing
    Nothing → exceptionalReceiving
  exceptionalReceiving = map (shiftFor style parts <<< _.figure)
    parts.ofPhrase

slantSide ∷ Style → Parts → Record (Reserving (extent ∷ Extent))
slantSide style parts = withStroke (sideOf hungFromSlant hung)
  where
  hung = parts.ofPreposition.fragments <> prepositionBesideFork style parts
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
prepositionBesideFork ∷ Style → Parts → Array Fragment
prepositionBesideFork style parts = case parts.phrase.object of
  Plain slot
    | isJust (compoundOf slot) → [ word ]
    | otherwise → []
  Forked _ → [ word ]
  where
  word = prepositionWord style parts.hanging parts.phrase parts.size
    parts.steps

shiftFor ∷ Style → Parts → Figure → Units
shiftFor style parts = receivingShift style parts.phrase parts.object

phraseFragments ∷ Parts → Array Fragment
phraseFragments parts = maybe [] fragments parts.ofPhrase
  where
  fragments found = [ found.figure.upright, found.figure.rising, found.adverb ]

xOf ∷ Point → Units
xOf (Point point) = point.x
