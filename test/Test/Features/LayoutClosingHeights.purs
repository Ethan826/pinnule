-- | Closing fork stacking has a fixed horizontal layout and an even
-- | last-line lattice, including when a ray rules out a candidate.
module Test.Features.LayoutClosingHeights (closingHeightsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Diagram (Branch(..), Fork, Part(..), Role(..), Sides(..))
import Domain.Extent (noExtent)
import Domain.Fragment (lower)
import Domain.Geometry (Point(..), Units, fromInt, negateUnits)
import Domain.Reserve (raysMet)
import Domain.ReserveBelow (nothingReserved)
import Domain.Shear (Heading(..), rayFrom)
import Domain.Slope (dimensions, threeFour)
import Effect (Effect)
import Effect.Class (liftEffect)
import Features.Layout.Branch (measuresOf)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.ForkArm (ArmLayout(..), stackDetails)
import Features.Layout.ForkHeights (MeasureAt, Settled, settledConjuncts)
import Features.Layout.ForkPlaced (plainLine)
import Features.Layout.ForkRows (wallRows)
import Features.Layout.ForkStack (stackedClosing)
import Features.Layout.InPlace (forkHolds)
import Features.Layout.Line (Measured, linePlanAt)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Style (Style, settingsOf)
import Features.Layout.Within (topOf)
import Test.Deferred (deferred)
import Test.Features.LayoutReservedPlacements (boxFragment)
import Test.Generators (at)
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

closingHeightsSpec ∷ Spec Unit
closingHeightsSpec = describe "G2e1 closing stack" do
  it "rounds the least odd depth of twelve up to sixteen" $ deferred \_ → do
    stackedClosing threeFour (fromInt 1) [ empty 12, empty 0 ]
      `shouldEqual` map fromInt [ 0, 16 ]
  it "searches even candidates when eight meets a ray and twelve clears"
    $ deferred \_ → raySteps unit `shouldEqual` Right
        { first: true, odd: false, depth: fromInt 16 }
  it "settles a closing fork with coordinated modifiers in two rounds"
    $ deferred \_ → map _.rounds (settled 2880) `shouldEqual` Right 2
  it "settles with the steep angle when the label alone exceeds 7.4 T"
    do
      -- One remeasurement after the initial measurement suffices.
      cap ← liftEffect (cappedRemeasurements 1)
      map angleAndRounds (settledThrough cap 10000) `shouldEqual`
        Right { fall: 56, rounds: 2 }
  it "keeps every conjunct's horizontal geometry when its room changes"
    $ deferred \_ → sameHorizontal unit `shouldEqual` Right true
  it "widens only the second of four gaps for deep content"
    $ deferred \_ →
        map offsetsOf (fourWithContent unit) `shouldEqual`
          Right (map fromInt [ 0, 5461, 12636, 18144 ])
  where
  offsetsOf settledFork = (stackDetails settledFork.stack).offsets
  angleAndRounds result =
    { fall: (dimensions (stackDetails result.stack).slope).fall
    , rounds: result.rounds
    }
  empty room =
    { columns: noExtent
    , room: fromInt room
    , least: mempty
    , reserved: nothingReserved
    }

-- | The first and last rooms are 2880 + 2406 + 175 = 5461.
-- | The rectangle under the second line reaches y = 7000, so the
-- | third needs 7000 + 75 + 100 = 7175. The fourth's 18097 rounds
-- | up to 18144 on the even steep lattice.
fourWithContent ∷ Unit → Either String Settled
fourWithContent _ = do
  style ← checkedStyle fixtureSettings
  let
    measured bottom =
      { fragment: boxFragment style 0 0 400 bottom, gaps: [], words: Nothing }
    pieces = NonEmptyArray.cons' (measured 1)
      [ measured 7000, measured 1, measured 1 ]
    stacking =
      { style
      , arms: ClosingArms
      , fork
      , spacing:
          { hair: fromInt 100
          , halfLine: fromInt 75
          , halfJoiner: fromInt 38
          , lineWidth: fromInt 150
          , link: fromInt 800
          }
      , written: { joiners: [ label, label, label ], correlative: Nothing }
      }
  lmap show (settledConjuncts stacking false (const (Right pieces)) pieces)
  where
  label =
    { text: "and"
    , size: { advance: fromInt 2880, ascent: fromInt 1120, descent: mempty }
    }

raySteps
  ∷ Unit → Either String { first ∷ Boolean, odd ∷ Boolean, depth ∷ Units }
raySteps _ = do
  style ← checkedStyle fixtureSettings
  let
    box = boxFragment style 5 0 6 1
    ray = rayFrom Downward (fromInt 1) (at 0 0)
    above = nothingReserved { rays = [ ray ] }
    below depth = nothingReserved
      { shapes = (lower (fromInt 4) depth box).shapes }
    meets depth = raysMet mempty [ above, below (fromInt depth) ]
    piece room reserved =
      { columns: noExtent, room: fromInt room, least: mempty, reserved }
    offsets = stackedClosing threeFour mempty
      [ piece 8 above, piece 0 (below mempty) ]
  pure
    { first: meets 8
    , odd: meets 12
    , depth: fromMaybe mempty (Array.last offsets)
    }

sameHorizontal ∷ Unit → Either String Boolean
sameHorizontal _ = do
  small ← settled 2880
  -- The label is deliberately long enough to bind instead of the
  -- coordinated modifiers' depth.
  large ← settled 40000
  pure
    ( (stackDetails small.stack).offsets /= (stackDetails large.stack).offsets
        && small.conjuncts == large.conjuncts
    )

settled ∷ Int → Either String Settled
settled = settledThrough identity

foreign import cappedRemeasurements ∷ Int → Effect (MeasureAt → MeasureAt)

settledThrough ∷ (MeasureAt → MeasureAt) → Int → Either String Settled
settledThrough limit advance = do
  style ← checkedStyle fixtureSettings
  first ← lmap show (measuredAt style [])
  let
    stacking =
      { style
      , arms: ClosingArms
      , fork
      , spacing:
          { hair: fromInt 100
          , halfLine: fromInt 75
          , halfJoiner: fromInt 38
          , lineWidth: fromInt 150
          , link: fromInt 800
          }
      , written:
          { joiners:
              [ { text: "and"
                , size:
                    { advance: fromInt advance
                    , ascent: fromInt 1120
                    , descent: mempty
                    }
                }
              ]
          , correlative: Nothing
          }
      }
  lmap show
    ( settledConjuncts stacking (forkHolds fork) (limit (measuredAt style))
        first
    )

-- | Measure the actual coordinated slot at its requested height, and
-- | solve its own bands before each stacking round.
measuredAt ∷ Style → Array Units → Either LayoutFailure (NonEmptyArray Measured)
measuredAt style heights = do
  first ← measured 0 fork.first.first
  last ← measured 1 (NonEmptyArray.head fork.rest).conjunct.first
  let width = max first.width last.width
  pure
    ( NonEmptyArray.cons' (onAxes 0 (first.atWidth width))
        [ onAxes 1 (last.atWidth width) ]
    )
  where
  height index = fromMaybe mempty (Array.index heights index)
  band = (settingsOf style).bandHeight
  onAxes index line = line
    { fragment = lower band (negateUnits (height index)) line.fragment }
  measured index slot = linePlanAt style Primary (height index) true
    (wallRows (wall index))
    (const (partAt index))
    (Plain slot)
    []
  partAt index part = plainLine
    ( (measuresOf (topOf style) Nothing).slotAt (Exact []) Primary
        (Point { x: mempty, y: height index })
        part
    )
  wall index =
    { sides: Closing
    , first: index == 0
    , last: index == 1
    , hair: fromInt 100
    , halfJoiner: fromInt 38
    , bandHeight: band
    , height: height index
    }

fork ∷ Fork
fork =
  { role: Primary
  , joinerRole: Connector
  , sides: Closing
  , first:
      { first: (slotOf "powers" []) { branches = [ coordinated ] }, rest: [] }
  , rest: NonEmptyArray.singleton
      { joiner: "and", conjunct: { first: slotOf "forces" [], rest: [] } }
  , correlative: Nothing
  , shared: []
  }
  where
  coordinated = Coordination
    { role: Secondary
    , joinerRole: Connector
    , first: slant "mental"
    , rest: NonEmptyArray.singleton { joiner: "and", branch: slant "moral" }
    }
  slant word = Slant { role: Secondary, word, dependents: [] }
