-- | The adverbs that modify a whole prepositional phrase: "only" in "only
-- | in the atmosphere" (notation reference 2.8, HL p. 33, P2-T03 ruling 3,
-- | owner rulings R1, R2 and R6).
-- |
-- | The first hangs from the junction on a slant parallel to the
-- | preposition's, nearly in line with it, set off at right angles only
-- | as far as its word needs from the shapes drawn near it, and joined to
-- | the junction by the shortest stroke when it is set off at all
-- | (`Features.Layout.AdverbOffset`).
-- |
-- | Each later adverb of the whole phrase hangs lower, from a level leg
-- | that leaves the preposition's slant below everything hung before it
-- | (`Features.Layout.Hanging`, `dependentsAfter`), so below the junction
-- | and never above it, where the preposition's own adverbs hang (R2 b,
-- | R3); the preposition's slant then runs on past the junction to that
-- | leg. Every stroke is drawn in the role of the preposition's slant.
module Features.Layout.PhraseAdverbs
  ( Junction
  , phraseAdverbs
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram (Branch(..))
import Domain.Fragment (Fragment)
import Domain.Primitive (Primitive)
import Domain.Shear (ShelfInterval)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , maxCorner
  , times
  )
import Features.Layout.AdverbOffset (offsetSteps)
import Features.Layout.AdverbPlacing (hungAt)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.Hanging
  ( HangBranch
  , Hung
  , Principal
  , dependentsAfter
  )
import Features.Layout.LineDescenders (boxesOnLine)
import Features.Layout.PhraseLine (Line)
import Features.Layout.Style (Style, sizeOf)

-- | Where the phrase's horizontal leaves the preposition's slant, in steps
-- | down the slant, the phrase's line when the adverbs given hang
-- | from the slant below the junction, the phrase's name, and what the
-- | object draws there, moved as those adverbs move it, whose words'
-- | descenders the first adverb's slants must clear (P2-T04d ruling 4),
-- | whether the object stands still whatever hangs there, and the shelf
-- | of the preposition's own adverbs (review 4, F4).
type Junction =
  { steps ∷ Units
  , lineFor ∷ Hung → Line
  , phrase ∷ String
  , objectFor ∷ Hung → Array Primitive
  , objectStill ∷ Boolean
  , besideShelf ∷ Array ShelfInterval
  }

-- | The adverbs of the whole phrase at the junction given: the first
-- | from the junction, each later one on a leg below it.
phraseAdverbs
  ∷ HangBranch
  → Style
  → Principal
  → Junction
  → Array Branch
  → Either LayoutFailure Hung
phraseAdverbs hang style principal junction adverbs =
  maybe (Right none) firstThenRest (Array.uncons adverbs)
  where
  none = { fragments: [], lastSteps: Nothing, bottom: Nothing }
  firstThenRest split =
    firstAdverb hang style principal junction split
      >>= laterAdverbs hang style principal split.tail

-- | The adverbs after the first, each on a leg below those before it.
laterAdverbs
  ∷ HangBranch
  → Style
  → Principal
  → Array Branch
  → Hung
  → Either LayoutFailure Hung
laterAdverbs hang style principal rest first =
  dependentsAfter hang style principal first rest

-- | The first adverb, hung at the least offset at which it clears the
-- | line drawn with it and the adverbs after it in place.
firstAdverb
  ∷ HangBranch
  → Style
  → Principal
  → Junction
  → { head ∷ Branch, tail ∷ Array Branch }
  → Either LayoutFailure Hung
firstAdverb hang style principal junction split = do
  size ← measured (sizeOf style word)
  let
    placing =
      { hang
      , style
      , principal
      , junction: at
      , lineFor
      , continued: not (Array.null split.tail)
      , adverb: split.head
      , size
      , names: { phrase: junction.phrase, adverb: word }
      , boxesFor
      , objectStill: junction.objectStill
      , besideShelf: junction.besideShelf
      }
  steps ← offsetSteps placing
  startedWith junction.steps <$> hungAt placing steps
  where
  word = wordOf split.head
  at = displace principal.hanging.attachment (stepsDown junction.steps)
  withLater fragments = laterAdverbs hang style principal split.tail
    (startedWith junction.steps fragments)
  lineFor fragments = junction.lineFor <$> withLater fragments
  boxesFor fragments = withLater fragments
    >>= boxesOnLine style principal.hanging.role (yOf at) <<< junction.objectFor

-- | The first adverb's fragments, hung from the junction `steps` down.
startedWith ∷ Units → Array Fragment → Hung
startedWith steps fragments =
  { fragments
  , lastSteps: Just steps
  , bottom: maximum (map bottomOf fragments)
  }

-- | The word an adverb's slant carries; a coordination's, its first
-- | conjunct's.
wordOf ∷ Branch → String
wordOf branch = case branch of
  Slant slant → slant.word
  Phrase phrase → phrase.preposition
  Coordination coordination → wordOf coordination.first

bottomOf ∷ Fragment → Units
bottomOf fragment = yOf (maxCorner fragment.bounds)

-- | `steps` steps along the slant.
stepsDown ∷ Units → Offset
stepsDown steps = Offset
  { x: times modifierDimensions.run steps
  , y: times modifierDimensions.fall steps
  }

yOf ∷ Point → Units
yOf (Point point) = point.y
