-- | Where the descender clearance stops (P2-T04d, review findings F2 and
-- | F3), with the fixed metric at 1600 and the reference settings, as in
-- | `Test.Features.LayoutDescenders`:
-- |
-- | - a fork's shape stays fixed and moves as a whole past a neighboring
-- |   stretch's overhanging descender ink (G2d ruling 9);
-- | - a whole-phrase figure clears a descender 100000 deep, with the
-- |   centered object's words moving as the receiving line grows.
-- |   The search skips steps at which the upright still meets the ink.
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
import Test.DescendersLayout
  ( deepInk
  , drawnWith
  , faultsOf
  , figureDepth
  , hangingXs
  , ink
  , receivingAttachmentClear
  , whole
  , wordFromLanding
  )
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
    it "moves an opening fork's apex beyond neighboring descender ink"
      $ deferred \_ → do
          -- g advances 960, its ink reaches 5000 from its start in
          -- the divider's bands. The right side needs 5000 + 175 =
          -- 5175, so the centered least width is 9389. The fork's
          -- stub of 560 and its own empty merged segment of 800
          -- give the apex at 10749. Without ink, the subject's own
          -- width is 2080 and the apex is at 3440.
          map hangingXs (drawnWith [ ink "g" 0 5000 ] gThenFork)
            `shouldEqual` Right [ whole 10749 ]
          map hangingXs (drawnWith [] gThenFork)
            `shouldEqual` Right [ whole 3440 ]
    it "sets a phrase's adverb off a deep descender within 6 references"
      $ deferred \_ → do
          -- R12: at landing L the deep rectangle must move until its left
          -- edge is L + ceil(100 + 37.5 × 21 / 29) = L + 128. At depth
          -- 2079, L = 1650, so the ink starts at 1778. It lies across the
          -- entire height of m's box. Its rightmost corner is at
          -- 395 + (960 × 33 + 1280 × 56) / 65 = 1985.154, which needs
          -- another 102 units (margin and angle allowance). The first
          -- ink start beyond 2087.154 is 2098, sixteen steps further.
          -- At fifteen steps it is 2078. Depth: 2079 + 16 × 21 = 2415.
          timed ← liftEffect timedRounds
          compared timed `shouldEqual`
            { drawn: true, withinRatio: true, ratio: ratioOf timed }
          faultsOf [ deepA ] deep `shouldEqual` Right []
          map figureDepth (drawnWith [ deepA ] deep)
            `shouldEqual` Right (Just (whole 2415))
          map (wordFromLanding "ab") (drawnWith [ deepA ] deep)
            `shouldEqual` Right (Just (whole 200128))
    it "keeps a receiving modifier clear when the deep figure is lowered"
      $ deferred \_ → do
          -- The modifier sits on the same receiving stretch. The deep
          -- ink still binds the figure sixteen steps below its first
          -- depth, and the modifier must clear the rising side there.
          map figureDepth (drawnWith [ deepA ] (deepWith [ "n" ]))
            `shouldEqual` Right (Just (whole 2415))
          map (receivingAttachmentClear "n")
            (drawnWith [ deepA ] (deepWith [ "n" ]))
            `shouldEqual` Right (Just true)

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
deep = deepWith []

deepWith ∷ Array String → Diagram
deepWith modifiers = clause (slotOf "s" [])
  { words: NonEmptyArray.singleton "v"
  , branches:
      [ Phrase
          { role: Secondary
          , preposition: "in"
          , dependents: []
          , object: Plain (slotOf "ab" modifiers)
          , phraseDependents:
              [ Slant { role: Secondary, word: "m", dependents: [] } ]
          }
      ]
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
  []
