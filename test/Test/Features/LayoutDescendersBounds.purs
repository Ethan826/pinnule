-- | Where the descender clearance stops (P2-T04d, review findings F2 and
-- | F3), with the fixed metric at 1600 and the reference settings, as in
-- | `Test.Features.LayoutDescenders`:
-- |
-- | - a fork's arms are not modifier slants and are never moved for
-- |   descenders (owner ruling R2), though a neighboring slot's ink lies
-- |   over them;
-- | - a phrase's adverb set off a descender 100000 deep, under an object
-- |   that does not move with it, skips each forbidden run whole.
-- |   Stepping one offset at a time, it took 25 s.
-- |
-- | That search is arithmetic and measures no text, so it is timed, but
-- | against a reference rather than a clock (P3-T01b ruling 2): in this
-- | process, the deep drawing and the same drawing with the descender's
-- | box removed are each timed five times, interleaved, and the smallest
-- | deep time must be at most 6 times the smallest reference time
-- | (session ruling R2, replacing ruling 2's 20). Load slows both alike,
-- | so the ratio depends little on it. At P3-T01b's base the ratio
-- | measured 2.08, 2.18, 2.16 and 2.10 in four runs, and 2.38 under
-- | artificial load: a margin of 6 / 2.38 = 2.5. About half the deep
-- | drawing's time is layout it shares with the reference, so the factor
-- | sits near the base: a mutant that checks each step of the deep search
-- | ten times measured 8.40, and fails.
module Test.Features.LayoutDescendersBounds
  ( layoutDescendersBoundsSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), isRight)
import Data.Foldable (minimum)
import Data.Traversable (traverse)
import Data.Tuple (Tuple)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram
  ( Port(..)
  , Branch(..)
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

-- | One round: whether each drawing was drawn, and how long the deep
-- | one and the reference took, in milliseconds.
type Round =
  { deepDrawn ∷ Boolean
  , referenceDrawn ∷ Boolean
  , deep ∷ Number
  , reference ∷ Number
  }

-- | One drawing: whether it was drawn, and how long it took.
type Timed = { drawn ∷ Boolean, milliseconds ∷ Number }

foreign import elapsedImpl ∷ Effect Number

-- | How many times each drawing is timed, interleaved.
rounds ∷ Int
rounds = 5

-- | The most the deep drawing's smallest time may be, as a multiple of
-- | the reference's smallest (session ruling R2, replacing ruling 2's 20).
mostRatio ∷ Number
mostRatio = 6.0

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
    it "sets a phrase's adverb off a deep descender within 6 references"
      $ deferred \_ → do
          -- a's ink runs from 200000 before its origin to 5000 past it
          -- and 100000 down, so the adverb's slant clears it only once
          -- its top lies the margin below the box: about 33000 steps of
          -- (-4, 3).
          timed ← liftEffect timedRounds
          compared timed `shouldEqual`
            { drawn: true, withinRatio: true, ratio: ratioOf timed }
          faultsOf [ deepA ] deep `shouldEqual` Right []

-- | Whether every drawing was drawn, and whether the smallest deep time
-- | is at most the ratio allowed of the smallest reference time; with
-- | that ratio, shown in a failure.
compared
  ∷ Array Round
  → { drawn ∷ Boolean, withinRatio ∷ Boolean, ratio ∷ Maybe Number }
compared timed =
  { drawn: Array.all bothDrawn timed
  , withinRatio: maybe false (_ <= mostRatio) (ratioOf timed)
  , ratio: ratioOf timed
  }
  where
  bothDrawn round = round.deepDrawn && round.referenceDrawn

-- | The smallest deep time over the smallest reference time.
ratioOf ∷ Array Round → Maybe Number
ratioOf timed = ado
  deepLeast ← minimum (map _.deep timed)
  referenceLeast ← minimum (map _.reference timed)
  in deepLeast / referenceLeast

-- | The rounds, one after another.
timedRounds ∷ Effect (Array Round)
timedRounds = traverse timedRound (Array.replicate rounds unit)

-- | The deep drawing timed, then the reference: the same drawing with the
-- | descender's box removed.
timedRound ∷ Unit → Effect Round
timedRound _ = do
  deepTimed ← timedDrawing [ deepA ]
  referenceTimed ← timedDrawing []
  pure
    { deepDrawn: deepTimed.drawn
    , referenceDrawn: referenceTimed.drawn
    , deep: deepTimed.milliseconds
    , reference: referenceTimed.milliseconds
    }

-- | The deep adverb's phrase drawn with the inks given, timed.
timedDrawing ∷ Array (Tuple String Ink) → Effect Timed
timedDrawing inks = do
  start ← elapsedImpl
  let drawn = isRight (drawnWith inks deep)
  end ← elapsedImpl
  pure { drawn, milliseconds: end - start }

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
  , clauses: []
  , port: NoPort
  }
  []
