-- | The work layout does on a chain of compound objects grows linearly
-- | with its depth (review round 1, F1), as P2-T03 required of a chain of
-- | phrases (`Test.Features.LayoutPhraseTiming`). The chain is the
-- | reviewer's: a phrase whose object is a fork of two conjuncts, the
-- | first of which holds the next such phrase, to the depth given. The
-- | work is counted as calls of the metric's advance: measuring each
-- | fork for its rise, for the rough search and again for the exact pass,
-- | each time measuring every fork below it, made the count grow as a
-- | power of the depth. Measured once, each fork adds the same count at
-- | each level.
module Test.Features.LayoutForkChain (layoutForkChainSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, isRight)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Diagram(..)
  , Divider(..)
  , Fork
  , Part(..)
  , Role(..)
  , Sides(..)
  , Slot
  )
import Domain.Geometry (Units, fromInt, toBigInt)
import Features.Layout.Precision
  ( ForkPrecisions
  , Precision(..)
  , forkPrecisions
  )
import JS.BigInt as BigInt
import Domain.TextMetrics (TextMetrics)
import Effect (Effect)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import Test.Deferred (deferred)
import Test.LayoutFixtures (laidOut)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | The metric whose advance counts its calls, and the count so far.
type Counted = { metrics ∷ TextMetrics, calls ∷ Effect Int }

foreign import countedImpl ∷ TextMetrics → Effect Counted

-- | The depths the chain is drawn at.
depths ∷ Array Int
depths = Array.range 1 6

layoutForkChainSpec ∷ Spec Unit
layoutForkChainSpec = describe "Features.Layout, a chain of forks" do
  it "measures each fork once: each level adds the same calls" do
    counts ← liftEffect (traverse callsAt depths)
    { drawn: map _.drawn counts, steps: stepsOf (map _.calls counts) }
      `shouldEqual`
        { drawn: map (const true) depths
        , steps: Array.replicate (Array.length depths - 2) 0
        }
  it "hands each part and shared modifier its own steps, in tree order"
    (deferred handsSteps)
  where
  handsSteps _ = do
    sharesOf (forkPrecisions (Exact (map fromInt [ 1, 2, 3, 4, 5 ])) hinted)
      `shouldEqual`
        { lines: [ [ Just [ 1, 2 ], Just [] ], [ Just [ 3 ] ] ]
        , shared: [ Just [ 4, 5 ] ]
        }
    sharesOf (forkPrecisions Rough hinted)
      `shouldEqual`
        { lines: [ [ Nothing, Nothing ], [ Nothing ] ], shared: [ Nothing ] }

-- | A precision's steps, `Nothing` for a rough one.
type Steps = Maybe (Array Int)

-- | The steps of each precision.
sharesOf
  ∷ ForkPrecisions → { lines ∷ Array (Array Steps), shared ∷ Array Steps }
sharesOf shares =
  { lines: map (map stepsIn) shares.lines, shared: map stepsIn shares.shared }

stepsIn ∷ Precision → Steps
stepsIn precision = case precision of
  Rough → Nothing
  Exact steps → exactSteps steps

exactSteps ∷ Array Units → Steps
exactSteps steps = Just (map intOf steps)

intOf ∷ Units → Int
intOf units = fromMaybe 0 (BigInt.toInt (toBigInt units))

-- | A fork whose first conjunct holds a phrase with a phrase in its
-- | object, then an object divider and a plain object; whose second holds
-- | one phrase; and which shares one phrase with a phrase in its object:
-- | 2, 0, 1 and 2 steps in tree order.
hinted ∷ Fork
hinted =
  { role: Secondary
  , joinerRole: Connector
  , sides: Opening
  , first:
      { first: word "a" [ phraseOf (Plain (word "b" [ phraseOf leaf ])) ]
      , rest: [ { divider: DirectObject Secondary, slot: leaf } ]
      }
  , rest: NonEmptyArray.singleton { joiner: "and", conjunct: second }
  , correlative: Nothing
  , shared: [ phraseOf (Plain (word "d" [ phraseOf leaf ])) ]
  }
  where
  leaf = Plain (word "e" [])
  second = { first: word "c" [ phraseOf leaf ], rest: [] }

-- | Whether the chain of the depth given is drawn, and how many times the
-- | advance is called to draw it.
callsAt ∷ Int → Effect { drawn ∷ Boolean, calls ∷ Int }
callsAt depth = do
  counted ← countedImpl referenceMetrics
  let drawn = isRight (styled counted.metrics >>= drawnChain)
  calls ← counted.calls
  pure { drawn, calls }
  where
  drawnChain style = laidOut style (chainOf depth)

styled ∷ TextMetrics → Either String Style
styled metrics = lmap show
  (mkStyle metrics (settingsAt (fromInt 1600)) ∷ Either Refusal Style)

type Refusal = Variant (StyleErrors ())

-- | How much each level's count grows by more than the level before's:
-- | all zero when every level adds the same.
stepsOf ∷ Array Int → Array Int
stepsOf counts = Array.zipWith (-) (Array.drop 1 growths) growths
  where
  growths = Array.zipWith (-) (Array.drop 1 counts) counts

-- | "s | v in a and b", the first conjunct holding the chain one level
-- | shorter, to the depth given.
chainOf ∷ Int → Diagram
chainOf depth = ClauseDiagram
  { role: Primary
  , first: Plain (word "s" [])
  , rest:
      [ { divider: SubjectPredicate Primary
        , slot: Plain (word "v" (linkOf depth))
        }
      ]
  }

-- | The phrase at this level and, below its first conjunct, the rest.
linkOf ∷ Int → Array Branch
linkOf depth
  | depth <= 0 = []
  | otherwise = levelOf depth

-- | The phrase at the depth given, the rest of the chain below it.
levelOf ∷ Int → Array Branch
levelOf depth = [ phraseOf (forkOf (linkOf (depth - 1))) ]

phraseOf ∷ Part → Branch
phraseOf object = Phrase
  { role: Secondary
  , preposition: "in"
  , dependents: []
  , object
  , phraseDependents: []
  }

forkOf ∷ Array Branch → Part
forkOf below = Forked
  { role: Secondary
  , joinerRole: Connector
  , sides: Opening
  , first: { first: word "a" below, rest: [] }
  , rest: NonEmptyArray.singleton
      { joiner: "and", conjunct: { first: word "b" [], rest: [] } }
  , correlative: Nothing
  , shared: []
  }

word ∷ String → Array Branch → Slot
word text branches =
  { words: NonEmptyArray.singleton text
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
