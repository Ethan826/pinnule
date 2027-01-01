-- | G4e: a preposition's word moves down a longer slant
-- | (`Features.Layout.PrepositionPlace`). With c the least step with room
-- | for the word and b the step at which the word where it stood clears
-- | whatever is drawn, the word at step s moves down by the lesser of
-- | half of s - c, rounded down, and s - b, and never up. The cases take
-- | c and b as layout gives them for the fixed metric and pick s from
-- | them, so that each case holds whatever their values:
-- |
-- | - "in", at 1600 units two letters of 960, ascent 1280 and descent
-- |   320, whose move is half of s - c once s lies far enough past b;
-- | - the same with a descent of 16000, whose box reaches so deep that b
-- |   lies at least 4 steps past c, checked first, so that below b, and
-- |   just past it, the cap decides.
-- |
-- | A part known of a phrase hung from a step where its word moves
-- | (`Features.Layout.PhraseBound`) holds the word where it is drawn.
module Test.Features.LayoutPrepositionPlace
  ( layoutPrepositionPlaceSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Lazy (force)
import Data.Maybe (Maybe(..), isJust)
import Domain.Diagram (Branch(..), Part(..), PhraseBranch, Role(..))
import Domain.Extent (Extent, merge)
import Domain.Fragment (Fragment)
import Domain.Geometry
  ( Point(..)
  , Units
  , displace
  , fromInt
  , negateUnits
  , times
  )
import Effect.Aff (Aff)
import Features.Layout.Branch (conjunctPrepared)
import Features.Layout.Hanging (Hanging)
import Features.Layout.Lowering (Lowering(..))
import Features.Layout.ObjectCache (noObjects)
import Features.Layout.Precision (Precision(..))
import Features.Layout.PrepositionPlace
  ( carryingSteps
  , lowestBound
  , movedSteps
  , placedWord
  , wordSteps
  )
import Features.Layout.Slant (SlantWord(..), wordOffset)
import Features.Layout.SlantSpacing (Support(..))
import Features.Layout.Style (Style)
import Features.Layout.TextBox (TextSize)
import Test.Deferred (deferred)
import Test.DrawingShapes (labelOf)
import Test.LayoutFixtures (referenceStyle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)
import Test.UnderFixtures (slant, slotWith)

layoutPrepositionPlaceSpec ∷ Spec Unit
layoutPrepositionPlaceSpec =
  describe "Features.Layout, a preposition's word on a longer slant" do
    -- Where the word stood before G4e: the attachment moved by the
    -- word's offset along the slant, computed apart from the drawing.
    it "starts the label where it did with the junction at c" $ withStyle
      \style → labelStarts (placedWord style (placing []) (least style usual))
        `shouldEqual` [ legacyStart style ]
    -- s - c is 2k and 2k + 1, k past any room b - c leaves, so the cap,
    -- s - b, is at least k + 3 more than the move.
    it "moves half of s - c, rounded down, even and odd" $ withStyle \style →
      map (movedSteps style anchor usual) (evenAndOdd style)
        `shouldEqual` [ half style, half style ]
    it "puts b at least 4 steps past c for a deep descent" $ withStyle
      \style → (room style deep >= fromInt 4) `shouldEqual` true
    -- At b - 1, half of s - c is at least 1, and the word stays.
    it "stays above b, though half of s - c is more" $ withStyle \style →
      movedSteps style anchor deep (lowestBound style anchor deep <> back)
        `shouldEqual` mempty
    -- At b + 1, half of s - c is at least 2, and the word moves 1.
    it "moves no further than s - b, with a move still left" $ withStyle
      \style →
        movedSteps style anchor deep (lowestBound style anchor deep <> past)
          `shouldEqual` past
    it "holds the word of a preposition with an adverb of its own" $ withStyle
      \style →
        { own: wordSteps style (placing [ slant "just" ]) (evenStep style)
        , whole: wordSteps style (placingWhole [ slant "only" ])
            (evenStep style)
        }
          `shouldEqual` { own: mempty, whole: half style }
    it "knows, where the word moves, a part holding it as drawn" $ withStyle
      knownHoldsWord
  where
  back = fromInt (-1)
  past = fromInt 1

-- | The size "in" has at 1600 in the fixed metric.
usual ∷ TextSize
usual = { advance: fromInt 1920, ascent: fromInt 1280, descent: fromInt 320 }

-- | "in" with a descent of 16000.
deep ∷ TextSize
deep = usual { descent = fromInt 16000 }

-- | A slant hanging at the origin under a line of words.
anchor ∷ Hanging
anchor =
  { attachment: Point { x: fromInt 0, y: fromInt 0 }
  , role: Secondary
  , support: UnderWords Primary
  }

-- | "in x" hanging from the anchor, with the preposition's adverbs given.
placing
  ∷ Array Branch
  → { hanging ∷ Hanging, phrase ∷ PhraseBranch, size ∷ TextSize }
placing dependents =
  { hanging: anchor, phrase: phraseWith dependents [], size: usual }

-- | "in x" hanging from the anchor, with the whole phrase's adverbs given.
placingWhole
  ∷ Array Branch
  → { hanging ∷ Hanging, phrase ∷ PhraseBranch, size ∷ TextSize }
placingWhole adverbs =
  { hanging: anchor, phrase: phraseWith [] adverbs, size: usual }

phraseWith ∷ Array Branch → Array Branch → PhraseBranch
phraseWith dependents phraseDependents =
  { role: Secondary
  , preposition: "in"
  , dependents
  , object: Plain (slotWith "x" [])
  , phraseDependents
  }

-- | The starts of the fragment's labels.
labelStarts ∷ Fragment → Array Point
labelStarts fragment = map _.start (Array.mapMaybe labelOf fragment.primitives)

-- | Where the word of "in" under the anchor started before G4e.
legacyStart ∷ Style → Point
legacyStart style = displace anchor.attachment
  (wordOffset style anchor.role anchor.support PrepositionWord)

-- | c for the size.
least ∷ Style → TextSize → Units
least style size = carryingSteps style anchor size

-- | b - c for the size.
room ∷ Style → TextSize → Units
room style size = lowestBound style anchor size
  <> negateUnits (least style size)

-- | The move expected at s = c + 2k and c + 2k + 1: k, three steps past
-- | any room b - c leaves.
half ∷ Style → Units
half style = max mempty (room style usual) <> fromInt 3

evenStep ∷ Style → Units
evenStep style = least style usual <> times 2 (half style)

evenAndOdd ∷ Style → Array Units
evenAndOdd style = [ evenStep style, evenStep style <> fromInt 1 ]

-- | A phrase "in x" hung from a step far past b, where its word moves:
-- | the part known there is known, holds the word as drawn, and lies
-- | within what the phrase draws there.
knownHoldsWord ∷ Style → Aff Unit
knownHoldsWord style = either (fail <<< show) checked measuredThere
  where
  measuredThere = do
    ready ← conjunctPrepared (Exact []) style 0 anchor branch
    known ← ready.within (const false) step noObjects
    hung ← ready.hang (Just (FromStep step)) noObjects
    pure { known: known.value, drawn: hung.value.extent }
  step = least style usual
    <> times 2 (max mempty (room style usual) <> fromInt 20)
  branch = Phrase (phraseWith [] [])
  word = (placedWord style (placing []) step).extent
  moved = wordSteps style (placing []) step
  checked found = do
    (moved > mempty) `shouldEqual` true
    isJust found.known `shouldEqual` true
    map holdsWord found.known `shouldEqual` Just true
    map (drawnHolds found.drawn) found.known `shouldEqual` Just true
  holdsWord part = holds part.fixed word
  drawnHolds drawn part = holds drawn part.fixed

-- | Whether the first extent holds the second.
holds ∷ Extent → Extent → Boolean
holds outer inner = merge outer inner == outer

-- | The check run with the reference style when the test runs.
withStyle ∷ (Style → Aff Unit) → Aff Unit
withStyle check = deferred \_ → either fail check (force referenceStyle)
