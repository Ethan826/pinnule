-- | What a prepositional phrase draws once its parts are measured with
-- | its junction at a step (`Features.Layout.Phrase`; notation reference
-- | 2.8, P2-T03 rulings 3 and 5, owner rulings R2 and R6).
-- |
-- | The slant has a tail below the junction (G2c ruling 1). An adverb of
-- | the whole phrase at the corner keeps the mitered join, and a second
-- | adverb keeps the slant extension past its leg (G2c ruling 3).
-- | Kennedy's fit ("Drawing Trees", 1996) puts the object clear of the
-- | slant and its dependents, including their rays and shelves. This
-- | supplies the floor for centering a plain object's words and modifiers
-- | (`ObjectCenter`). Whole-phrase adverbs, forks and compound appositives
-- | keep the original object placement (G2c R18, rulings 5 and 7).
module Features.Layout.PhraseParts
  ( Parts
  , drawn
  , lineDrawn
  , lineEnds
  , objectDrawn
  , objectStaysPut
  , leastObjectShift
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..), isJust, maybe, maybe')
import Domain.Diagram (Part(..), PhraseBranch, Port(..), Role)
import Domain.Diagram.Appositive (compoundOf)
import Data.Either (Either)
import Domain.Extent (CornerPoint, Extent, bandsOf, merge)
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
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Hanging (Hanging, Hung)
import Features.Layout.Junction (Drawn)
import Features.Layout.ObjectCenter
  ( Position
  , centerableSlot
  , centeredObject
  , positionOn
  , wordsBegin
  )
import Features.Layout.ObjectConnections (reconnectObject)
import Features.Layout.ObjectInset (objectInset)
import Features.Layout.Reserved (overlayClear, raysClear)
import Features.Layout.PhraseLine
  ( Line
  , lineFragments
  , slantExtent
  , slantShapes
  , stepsFrom
  , stepsPast
  , tailSteps
  )
import Features.Layout.Slant (slantWord)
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
  , ofPhrase ∷ Hung
  , object ∷ SlotParts
  , descenders ∷ Array (Array CornerPoint)
  , portWidth ∷ Units
  }

-- | The placements a refusal names: the object at its junction, and the
-- | first adverb of the whole phrase off the slant.
atJunction ∷ String
atJunction = "a phrase's object at its junction"

offSlant ∷ String
offSlant = "an adverb off its phrase's slant"

-- | The preposition's word and line, the preposition's adverbs, the
-- | object moved clear of what hangs from the slant, and the adverbs of
-- | the whole phrase; its junction's step recorded before those of the
-- | phrases in its object. Refused by name if a shape of one piece meets
-- | a ray of another (P3-T02a ruling 3): first among all but the adverbs
-- | of the whole phrase, the object moved down the slant to its
-- | junction, then with them, hung off the slant there
-- | (`Features.Layout.Reserved`).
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
    (NonEmptyArray.cons' word (beforeAdverbs <> parts.ofPhrase.fragments))
  pure (whole { junctions = Array.cons parts.steps object.junctions })
  where
  word = slantWord style parts.hanging parts.phrase.preposition
    parts.size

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
  oldStart _ = (settingsOf style).wordPadding <> objectShift style parts
  movedStart found = wordsBegin parts.object <> found.words
    <> negateUnits (xOf ends.junction)

-- | Where the slant and the horizontal end, with the adverbs of the whole
-- | phrase the parts hold.
lineEnds ∷ Style → Parts → Line
lineEnds style parts = lineOf style parts end
  where
  end = maybe' oldEnd _.end (centeredAt style parts)
  oldEnd _ = objectEnd style parts

-- | The object as drawn: moved right by its shift.
objectDrawn ∷ Style → Parts → Fragment
objectDrawn style parts = case centeredAt style parts of
  Just found → centeredObject parts.object found
  Nothing → shiftedObject style parts

-- | Whether the object stands in the same place whatever hangs from the
-- | slant: it moves right by the larger of its inset and Kennedy's fit
-- | of its branches and reservations after what hangs there
-- | (`objectShift`), and with no branches, rays or shelf there is nothing
-- | to fit, so it moves by its inset alone.
objectStaysPut ∷ SlotParts → Boolean
objectStaysPut object = Array.null (bandsOf (branchesExtent object))
  && Array.null object.fragment.rays
  && Array.null object.fragment.shelf

-- | The least the object of a phrase drawn in the role moves right: what
-- | its inset adds to the word padding.
leastObjectShift ∷ Style → Role → Units
leastObjectShift style role =
  objectInset style role <> negateUnits (settingsOf style).wordPadding

connectedObject ∷ Style → Parts → Either LayoutFailure Fragment
connectedObject style parts =
  case parts.phrase.object, centeredAt style parts of
    Plain slot, Just found → reconnectObject style slot.port parts.object found
    _, _ → pure (shiftedObject style parts)

shiftedObject ∷ Style → Parts → Fragment
shiftedObject style parts = shift (objectShift style parts)
  parts.object.fragment

centeredAt ∷ Style → Parts → Maybe Position
centeredAt style parts = positioned <$> centerableSlot parts.phrase
  where
  positioned slot = positionOn style (width slot.port) parts.object
    parts.descenders
    (objectShift style parts)
  width port = if port == LineEnd then parts.portWidth else mempty

-- | Where the horizontal ends: at the end of the object's stretch, moved
-- | right by the object's shift.
objectEnd ∷ Style → Parts → Point
objectEnd style parts = displace parts.object.fragment.anchors.right
  (Offset { x: objectShift style parts, y: fromInt 0 })

-- | The phrase's line, its horizontal ending at the point given.
lineOf ∷ Style → Parts → Point → Line
lineOf style parts end =
  { attachment
  , junction: stepsFrom attachment parts.steps
  , slantEnd: stepsFrom attachment (slantSteps style parts)
  , end
  }
  where
  attachment = parts.hanging.attachment

-- | The floor from the inset and the fit of the branches and reservations.
objectShift ∷ Style → Parts → Units
objectShift style parts = maybe inset (max inset) fitted
  where
  settings = settingsOf style
  inset = leastObjectShift style parts.hanging.role
  fitted = fitClear (sixteenthOfEm settings) (slantSide style parts)
    (reservedOf parts.object)

slantSide ∷ Style → Parts → Record (Reserving (extent ∷ Extent))
slantSide style parts = withStroke (sideOf hungFromSlant hung)
  where
  hung = parts.ofPreposition.fragments <> parts.ofPhrase.fragments
    <> prepositionBesideFork style parts
  line = lineOf style parts parts.object.fragment.anchors.right
  stroke = slantExtent style parts.hanging.role line
  hungFromSlant = foldl merge stroke (map _.extent hung)
  withStroke side = side
    { shapes = slantShapes style parts.hanging.role line <> side.shapes }

-- | The object as `objectShift` fits it: its branches' extent and shapes,
-- | and the whole object's rays and shelf.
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
  word = slantWord style parts.hanging parts.phrase.preposition
    parts.size

-- | The tail ends below the junction unless an adverb of the whole phrase
-- | hangs there. Later whole-phrase adverbs keep their existing extension.
slantSteps ∷ Style → Parts → Units
slantSteps style parts = maybe withTail (max parts.steps <<< below)
  parts.ofPhrase.lastSteps
  where
  withTail = parts.steps <> tailSteps style
  below steps = if steps > parts.steps then stepsPast style steps else steps

xOf ∷ Point → Units
xOf (Point point) = point.x
