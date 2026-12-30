-- | G4d's raise fits a phrase against what a later part's own fragment
-- | reserves, the ray and shelf of a relative clause pending on it, as
-- | well as against its branches (ruling R37, gate 3's F1); not
-- | against its words, nor what the phrase's own slot reserves
-- | (`Features.Layout.UnderRaising`). The fixed metric at 1600 and the
-- | reference settings.
module Test.Features.LayoutUnderReserved (layoutUnderReservedSpec) where

import Prelude

import Data.Array as Array
import Data.Either (hush)
import Data.Maybe (Maybe)
import Data.TraversableWithIndex (traverseWithIndex)
import Domain.Diagram (Part(..), Role(..), Slot)
import Domain.Fragment (Fragment)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.LineMeasure (Measured, ordinarily)
import Features.Layout.Style (Style)
import Features.Layout.UnderRaising (raisingOf, rightOf)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.UnderFixtures (fixedStyle, phrase, relativeOf, slotWith)

-- | How many rays and shelf intervals some fragments hold.
type Reserved = { rays ∷ Int, shelf ∷ Int }

-- | What stands to the right of a phrase, as counted, and what the slot
-- | holding the clause reserves, as measured.
type Standing =
  { later ∷ Maybe Reserved
  , control ∷ Maybe Reserved
  , own ∷ Maybe Reserved
  , pending ∷ Maybe Reserved
  }

layoutUnderReservedSpec ∷ Spec Unit
layoutUnderReservedSpec = describe "G4d what a later part reserves" do
  -- "in" stands before "v" holding a clause: every ray and shelf
  -- interval "v" reserves, some of each, stands to its right, and none
  -- before "v" without the clause; to the right of "on y" in "v"
  -- itself, none.
  it "fits a raised phrase against a later slot's pending connector"
    $ deferred \_ →
        map checked (hush (fixedStyle unit))
          `shouldEqual` pure
            { allPending: true
            , reserves: pure true
            , control: pure { rays: 0, shelf: 0 }
            , own: pure { rays: 0, shelf: 0 }
            }

-- | Whether what stands to the right of "in" before the verb holding a
-- | clause is all the verb's fragment reserves, and whether that is some
-- | of each; and what stands to the right of "in" before the verb
-- | without it, and of "on y" in the verb's own slot.
checked
  ∷ Style
  → { allPending ∷ Boolean
    , reserves ∷ Maybe Boolean
    , control ∷ Maybe Reserved
    , own ∷ Maybe Reserved
    }
checked style =
  { allPending: found.later == found.pending
  , reserves: someOfEach <$> found.pending
  , control: found.control
  , own: found.own
  }
  where
  found = reservedRight style
  someOfEach reserved = reserved.rays > 0 && reserved.shelf > 0

-- | What stands to the right of "in" in the subject's slot: before a
-- | verb holding a relative clause, and before the same verb without
-- | it; to the right of "on y", the first phrase in that verb's own slot;
-- | and what that verb's fragment reserves.
reservedRight ∷ Style → Standing
reservedRight style =
  { later: countedRight [ subject, holdingVerb ]
  , control: countedRight [ subject, verb ]
  , own: countedRight [ holdingVerb ]
  , pending: reservedIn <<< pure <<< _.fragment <$>
      hush (measure 1 holdingVerb)
  }
  where
  measure = (lineMeasure style Primary).part ordinarily
  countedRight parts = rightOfFirst <$> hush (traverseWithIndex measure parts)
  subject = Plain (slotWith "s" [ phrase "in" "atmosphere" ])
  verb = Plain verbSlot
  holdingVerb = Plain (holding verbSlot)
  verbSlot = slotWith "v" [ phrase "on" "y", phrase "at" "z" ]

-- | What stands to the right of the first branch of the first part.
rightOfFirst ∷ Array Measured → Reserved
rightOfFirst measured = reservedIn
  (rightOf (raisingOf measured [] []) { part: 0, branch: 0 })

-- | The rays and shelf intervals of the fragments.
reservedIn ∷ Array Fragment → Reserved
reservedIn fragments =
  { rays: Array.length (Array.concatMap _.rays fragments)
  , shelf: Array.length (Array.concatMap _.shelf fragments)
  }

-- | The slot with a relative clause pending on it.
holding ∷ Slot → Slot
holding slot = slot { clauses = [ relativeOf (slotWith "b" []) ] }
