-- | What a prepositional phrase draws once its parts are measured with
-- | its junction at a step (`Features.Layout.Phrase`; notation reference
-- | 2.8, P2-T03 rulings 3 and 5, owner rulings R2 and R6).
-- |
-- | The slant ends at the junction, and slant and horizontal are one line
-- | with a mitered corner (`Features.Layout.PhraseLine`); only a second
-- | adverb of the whole phrase, on a leg below the junction (R2 b), makes
-- | the slant run on past that leg by the slant extension, the horizontal
-- | a stroke of its own. The object is moved right, never left: by the
-- | inset its words need beside the slant (`objectInset`), and by
-- | Kennedy's fit ("Drawing Trees", 1996) of its branches' extent after
-- | that of the slant and everything hanging from the slant, an em / 16
-- | apart, so that a branch of the object reaching left, toward the
-- | slant, clears them (R2 c), and their rays and shelves clear each
-- | other (`Domain.Reserve`, `fitClear`; P3-T02a ruling 3); the
-- | horizontal then runs from the junction to the object's moved end.
-- | The phrase's extent is that of all it draws, its horizontal and
-- | corner included.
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
import Data.Maybe (isJust, maybe)
import Domain.Diagram (Part(..), PhraseBranch, Role)
import Domain.Diagram.Appositive (compoundOf)
import Data.Either (Either)
import Domain.Extent (Extent, bandsOf, merge)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry
  ( Offset(..)
  , Point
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
import Features.Layout.ObjectInset (objectInset)
import Features.Layout.Reserved (overlayClear, raysClear)
import Features.Layout.PhraseLine
  ( Line
  , lineFragments
  , slantExtent
  , stepsFrom
  , stepsPast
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
  raysClear style atJunction (Array.cons word beforeAdverbs)
  whole ← overlayClear style offSlant word.anchors
    (NonEmptyArray.cons' word (beforeAdverbs <> parts.ofPhrase.fragments))
  pure (whole { junctions = junctions })
  where
  junctions = Array.cons parts.steps object.junctions
  word = slantWord style parts.hanging.attachment parts.phrase.preposition
    parts.size
  placed = objectDrawn style parts
  line = lineOf style parts placed.anchors.right
  lines = lineFragments style parts.hanging.role line
  object = pendingSupportedBy lines placed
  beforeAdverbs = parts.ofPreposition.fragments <> lines <> [ object ]

-- | What the junction is checked against: the junction, the slant's and
-- | the horizontal's ends and where the object's words start.
lineDrawn ∷ Style → Parts → Drawn
lineDrawn style parts =
  { steps: parts.steps
  , junction: ends.junction
  , slantEnd: ends.slantEnd
  , end: ends.end
  , wordsAt: (settingsOf style).wordPadding <> objectShift style parts
  }
  where
  ends = lineEnds style parts

-- | Where the slant and the horizontal end, with the adverbs of the whole
-- | phrase the parts hold.
lineEnds ∷ Style → Parts → Line
lineEnds style parts = lineOf style parts (objectEnd style parts)

-- | The object as drawn: moved right by its shift.
objectDrawn ∷ Style → Parts → Fragment
objectDrawn style parts = shift (objectShift style parts) parts.object.fragment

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

-- | How far right the object moves: the larger of what its inset adds to
-- | the word padding and Kennedy's fit of its branches after the slant's
-- | stroke and everything hung from the slant, never left. The bands and
-- | the shapes are its branches' alone, but the rays and the shelf are
-- | the whole object's, its own words' included (review 3, F4).
objectShift ∷ Style → Parts → Units
objectShift style parts = maybe inset (max inset) fitted
  where
  settings = settingsOf style
  inset = leastObjectShift style parts.hanging.role
  fitted = fitClear (sixteenthOfEm settings) (sideOf hungFromSlant hung)
    (reservedOf parts.object)
  hung = parts.ofPreposition.fragments <> parts.ofPhrase.fragments
    <> prepositionBesideFork style parts
  stroke = slantExtent style parts.hanging.role
    (lineOf style parts parts.object.fragment.anchors.right)
  hungFromSlant = foldl merge stroke (map _.extent hung)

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
  word = slantWord style parts.hanging.attachment parts.phrase.preposition
    parts.size

-- | How many steps the slant runs: to the junction, and past the leg of
-- | any adverb of the whole phrase below it by the slant extension.
slantSteps ∷ Style → Parts → Units
slantSteps style parts = maybe parts.steps (max parts.steps <<< below)
  parts.ofPhrase.lastSteps
  where
  below steps = if steps > parts.steps then stepsPast style steps else steps
