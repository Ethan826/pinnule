-- | Where the descender clearance stops (P2-T04d, review findings F2 and
-- | F3), with the fixed metric at 1600 and the reference settings, as in
-- | `Test.Features.LayoutDescenders`:
-- |
-- | - a fork's arms are not modifier slants and are never moved for
-- |   descenders (owner ruling R2), though a neighboring slot's ink lies
-- |   over them;
-- | - a phrase's adverb set off a descender 100000 deep, under an object
-- |   that does not move with it, skips each forbidden run whole, so the
-- |   drawing takes well under a second, timed in this process around
-- |   the layout alone. Stepping one offset at a time, it took 25 s.
module Test.Features.LayoutDescendersBounds
  ( layoutDescendersBoundsSpec
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), isRight)
import Data.Tuple (Tuple)
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Sides(..)
  )
import Effect (Effect)
import Effect.Class (liftEffect)
import Test.Deferred (deferred)
import Test.DescendersLayout (deepInk, drawnWith, faultsOf, hangingXs, ink)
import Test.Metrics (Ink)
import Test.LayoutDiagrams (clause, slotOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

foreign import elapsedImpl ∷ Effect Number

-- | The most the deep adverb's drawing may take, in milliseconds.
deepBudget ∷ Number
deepBudget = 1000.0

layoutDescendersBoundsSpec ∷ Spec Unit
layoutDescendersBoundsSpec =
  describe "Features.Layout, where descender clearance stops" do
    it "leaves an opening fork's apex in place under a subject's ink"
      $ deferred \_ →
          -- g's ink runs 5000 on from its origin, past the divider and
          -- over the predicate fork's lower arm, which starts at the
          -- apex on the baseline: the arm does not move, so neither
          -- does the apex.
          map hangingXs (drawnWith [ ink "g" 0 5000 ] gThenFork)
            `shouldEqual` map hangingXs (drawnWith [] gThenFork)
    it "sets a phrase's adverb off a deep descender in under a second"
      $ deferred \_ → do
          -- a's ink runs from 200000 before its origin to 5000 past it
          -- and 100000 down, so the adverb's slant clears it only once
          -- its top lies the margin below the box: about 33000 steps of
          -- (-4, 3).
          timed ← liftEffect timedDeep
          timed `shouldEqual` { drawn: true, withinBudget: true }
          faultsOf [ deepA ] deep `shouldEqual` Right []

-- | The deep adverb's phrase drawn, and whether it took under the budget.
timedDeep ∷ Effect { drawn ∷ Boolean, withinBudget ∷ Boolean }
timedDeep = do
  start ← elapsedImpl
  let drawn = isRight (drawnWith [ deepA ] deep)
  end ← elapsedImpl
  pure { drawn, withinBudget: end - start < deepBudget }

-- | a's ink, from 200000 before its origin to 5000 past it, 100000 down.
deepA ∷ Tuple String Ink
deepA = deepInk "a" (-200000) 5000 100000

-- | "g" with a predicate fork of "a" and "b" that opens after the divider
-- | and shares nothing.
gThenFork ∷ Diagram
gThenFork = ClauseDiagram
  { role: Primary
  , first: Plain (slotOf "g" [])
  , rest:
      [ { divider: SubjectPredicate Primary
        , slot: Forked
            { role: Primary
            , joinerRole: Connector
            , sides: Opening
            , first: line "a"
            , rest: NonEmptyArray.singleton
                { joiner: "and", conjunct: line "b" }
            , correlative: Nothing
            , shared: []
            }
        }
      ]
  }
  where
  line word = { first: slotOf word [], rest: [] }

-- | "v" with "in ab", its object plain, and "m" modifying the whole phrase.
deep ∷ Diagram
deep = clause (slotOf "s" [])
  { words: NonEmptyArray.singleton "v"
  , branches:
      [ Phrase
          { role: Secondary
          , preposition: "in"
          , dependents: []
          , object: Plain (slotOf "ab" [])
          , phraseDependents:
              [ Slant { role: Secondary, word: "m", dependents: [] } ]
          }
      ]
  , appositive: Nothing
  }
  []
