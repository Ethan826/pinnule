-- | A phrase's object measured where it is drawn when the junction moves
-- | past the step it was first measured at (P2-T04b review round 5, F1;
-- | continuation ruling 5; continuation round 2, F2).
-- |
-- | The first case observes the measuring itself. "for apples" is hung
-- | through layout's own phrase (`Features.Layout.Phrase`, `hungPhrase`)
-- | with its junction given at step 0, above the least step that carries
-- | the word, so that the junction must move down; its object is measured
-- | by layout's slot measuring, each measuring tagged with the height of
-- | the line it was measured at, recorded among the object's junctions,
-- | which moving an object keeps. The drawing's object must carry the
-- | height of the step the junction took: an object measured at step 0
-- | and moved there carries step 0's.
-- |
-- | The other two cases compare drawings: "for apples", its "apples"
-- | holding "for apples and by me" (`Test.CoordinatedTimingCases`), and
-- | "to the hero ... and the heroine", a fork holding C14's coordination
-- | (`Test.CoordinatedNested`), each hung with the junction given at step
-- | 0 must draw what it draws given the step it moved to. With nested
-- | coordinations hung below all to their right (owner ruling R1 of the
-- | continuation), an object measured at step 0 and moved down draws the
-- | same, so those two cases do not tell re-measuring from moving; the
-- | first does.
module Test.Features.LayoutRemeasured
  ( layoutRemeasuredSpec
  ) where

import Prelude

import Domain.Diagram as LayoutRole

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either, note)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch(..), Part(..), PhraseBranch, Role)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Point(..), Units, fromInt, times)
import Features.Layout.Branch (branchFragment, conjunctHang)
import Features.Layout.Failure (LayoutFailure, unplaceable)
import Features.Layout.Hanging (Hanging, branchRole)
import Features.Layout.Leg (Support(..))
import Features.Layout.Phrase (Measures, hungPhrase)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Slot (SlotParts, slotFragmentWith)
import Features.Layout.Style (Style)
import Domain.Slope (modifierDimensions)
import Domain.Grammar (Analysis)
import Test.CoordinatedNested (nestedInCompound)
import Test.CoordinatedTimingCases (applesTo)
import Test.CoordinationsIn (allCoordinations)
import Test.Deferred (deferred)
import Test.LayoutFixtures (referenceStyle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutRemeasuredSpec ∷ Spec Unit
layoutRemeasuredSpec =
  describe "Features.Layout, a phrase's object measured where drawn" do
    it "draws the object measured at the step the junction moves to" $
      deferred \_ → either fail
        (_ `shouldEqual` { moved: true, measuredThere: true })
        (force referenceStyle >>= tagged)
    it "draws a moved junction's object as measured at the step it moves to"
      do
        holdsFor (applesTo 2)
    it "draws a moved junction's fork as measured at the step it moves to"
      do
        holdsFor nestedInCompound
  where
  holdsFor analysis = deferred \_ → either fail
    ( _ `shouldEqual`
        { moved: true, primitives: true, extent: true, junctions: true }
    )
    (force referenceStyle >>= compared analysis)

-- | Whether "for apples", given step 0, moved its junction, and whether
-- | its object was measured with its line where the junction took it.
tagged ∷ Style → Either String { moved ∷ Boolean, measuredThere ∷ Boolean }
tagged style = do
  branch ← firstConjunct (applesTo 1)
  phrase ← note "not a phrase" (phraseOf branch)
  hung ← lmap show (hungPhrase (tagging style) style (hangingOf branch) phrase)
  case hung.junctions of
    [ step, height ] → pure (movedFrom step height)
    other → unexpectedJunctions other

-- | Whether the junction moved past step 0, and whether the object was
-- | measured at the height of the step it took.
movedFrom ∷ Units → Units → { moved ∷ Boolean, measuredThere ∷ Boolean }
movedFrom step height =
  { moved: step > fromInt 0
  , measuredThere: height == times modifierDimensions.fall step
  }

unexpectedJunctions ∷ ∀ a. Array Units → Either String a
unexpectedJunctions junctions = Left ("junctions " <> show junctions)

-- | Layout's measuring of a phrase drawn exactly, its junction given at
-- | step 0, its object's slot measured as layout measures one, tagged
-- | with the height of its line.
tagging ∷ Style → Measures
tagging style =
  { hang: hungAlone style
  , slotAt: taggedSlot style
  , precision: Exact [ fromInt 0 ]
  , below: Nothing
  , portWidth: mempty
  }

-- | A branch hung as layout hangs it at the origin, wherever it is told.
hungAlone ∷ Style → Hanging → Branch → Either LayoutFailure Fragment
hungAlone style _ branch = branchFragment style branch

-- | A slot measured with its line's left end at the point, the line's
-- | height recorded among its fragment's junctions.
taggedSlot
  ∷ Style
  → Precision
  → Role
  → Point
  → Part
  → Either LayoutFailure SlotParts
taggedSlot style _ role (Point point) part = case part of
  Plain slot → measuredMarked slot
  Forked _ → Left unexpected
  where
  measuredMarked slot =
    markedAt <$> slotFragmentWith branches style point.y slot
  branches =
    { measure: measureBranch
    , roleOf
    , lineRole: LayoutRole.Secondary
    , clause: const (Left unexpected)
    }
  measureBranch _ _ branch = branchFragment style branch
  roleOf _ = role
  unexpected = unplaceable
    { phrase: "the case's object is a slot", adverb: "not a fork" }
  markedAt parts = parts
    { fragment = (shift point.x parts.fragment) { junctions = [ point.y ] }
    , words = shift point.x parts.words
    , branches = map (shift point.x) parts.branches
    }

phraseOf ∷ Branch → Maybe PhraseBranch
phraseOf branch = case branch of
  Phrase phrase → Just phrase
  _ → Nothing

-- | Whether the junction given at step 0 moved, and whether the phrase
-- | so hung draws what it draws given the step it moved to.
compared
  ∷ Analysis
  → Style
  → Either String
      { moved ∷ Boolean
      , primitives ∷ Boolean
      , extent ∷ Boolean
      , junctions ∷ Boolean
      }
compared analysis style = do
  branch ← firstConjunct analysis
  moved ← hungFrom style (fromInt 0) branch
  step ← note "no junction" (Array.head moved.junctions)
  there ← hungFrom style step branch
  pure
    { moved: step > fromInt 0
    , primitives: moved.primitives == there.primitives
    , extent: moved.extent == there.extent
    , junctions: moved.junctions == there.junctions
    }

-- | The branch hung from the origin with its junction given at the step.
hungFrom ∷ Style → Units → Branch → Either String Fragment
hungFrom style step branch =
  lmap show (conjunctHang (Exact [ step ]) style 0 Nothing hanging branch)
  where
  hanging = hangingOf branch

hangingOf ∷ Branch → Hanging
hangingOf branch =
  { attachment: Point { x: fromInt 0, y: fromInt 0 }
  , role: branchRole branch
  , support: UnderWords LayoutRole.Primary
  }

-- | The first conjunct of the analysis's first coordination.
firstConjunct ∷ Analysis → Either String Branch
firstConjunct analysis = do
  coordinations ← allCoordinations analysis
  outer ← note "no coordination" (Array.head coordinations)
  pure outer.first
