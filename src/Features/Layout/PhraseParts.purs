-- | What a phrase draws once its parts are measured at its junction.
-- | The slant has a tail below the junction (G2c ruling 1, G4a ruling 5).
-- | The object stands where `Features.Layout.PhraseFit` puts it. The
-- | preposition's word is drawn where `Features.Layout.PrepositionPlace`
-- | puts it for the junction's step (G4e), and the object is fitted
-- | beside it there; what the junction's search is checked against reads
-- | the word where it stood before, as the search itself does.
module Features.Layout.PhraseParts
  ( module Fit
  , drawn
  , lineDrawn
  , lineEnds
  , objectDrawn
  , connectedObject
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe, maybe')
import Domain.Diagram (Part(..))
import Data.Either (Either)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Point(..), Units, negateUnits)
import Features.Layout.ConnectorLines (pendingSupportedBy)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Junction (Drawn)
import Features.Layout.ObjectCenter (centeredObject, wordsBegin)
import Features.Layout.ObjectConnections (reconnectObject)
import Features.Layout.PhraseFit
  ( Parts
  , PhraseAdverb
  , leastObjectShift
  , lineOf
  ) as Fit
import Features.Layout.PhraseFit
  ( Parts
  , centeredAt
  , exceptionalShift
  , lineOf
  , objectEnd
  )
import Features.Layout.PhraseLine (Line, lineFragments)
import Features.Layout.PrepositionPlace (drawnWord)
import Features.Layout.Reserved (overlayClear, raysClear)
import Features.Layout.Slant (slantWord)
import Features.Layout.Style (Style, settingsOf)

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
  word = drawnWord style parts

-- | What the junction is checked against: the junction, the slant's and
-- | the horizontal's ends and where the object's words start, the object
-- | fitted beside the word where it stood before G4e.
lineDrawn ∷ Style → Parts → Drawn
lineDrawn style parts =
  { steps: parts.steps
  , junction: ends.junction
  , slantEnd: ends.slantEnd
  , end: ends.end
  , wordsAt: maybe' oldStart movedStart position
  }
  where
  word = searchedWord style parts
  position = centeredAt style word parts
  ends = lineOf style parts (maybe' oldEnd _.end position)
  oldEnd _ = objectEnd style word parts
  oldStart _ = (settingsOf style).wordPadding
    <> exceptionalShift style word parts
  movedStart found = wordsBegin parts.object <> found.words
    <> negateUnits (xOf ends.junction)

-- | The slant and horizontal as drawn.
lineEnds ∷ Style → Parts → Line
lineEnds style parts = lineOf style parts end
  where
  word = drawnWord style parts
  end = maybe' oldEnd _.end (centeredAt style word parts)
  oldEnd _ = objectEnd style word parts

objectDrawn ∷ Style → Parts → Fragment
objectDrawn style parts = case centeredAt style word parts of
  Just found → centeredObject parts.object found
  Nothing → shiftedObject style word parts
  where
  word = drawnWord style parts

-- | The object as drawn at the junction, connected again where centered.
connectedObject ∷ Style → Parts → Either LayoutFailure Fragment
connectedObject style parts =
  case parts.phrase.object, centeredAt style word parts of
    Plain slot, Just found → reconnectObject style slot.port parts.object found
    _, _ → pure (shiftedObject style word parts)
  where
  word = drawnWord style parts

-- | The preposition's word where it stood before G4e, where the
-- | junction's search checks it (`Features.Layout.Junction`).
searchedWord ∷ Style → Parts → Fragment
searchedWord style parts =
  slantWord style parts.hanging parts.phrase.preposition parts.size

shiftedObject ∷ Style → Fragment → Parts → Fragment
shiftedObject style word parts = shift (exceptionalShift style word parts)
  parts.object.fragment

phraseFragments ∷ Parts → Array Fragment
phraseFragments parts = maybe [] fragments parts.ofPhrase
  where
  fragments found = [ found.figure.upright, found.figure.rising, found.adverb ]

xOf ∷ Point → Units
xOf (Point point) = point.x
