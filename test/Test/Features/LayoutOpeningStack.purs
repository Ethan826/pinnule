-- | Content and retained floors in the stacks of printed opening forks.
module Test.Features.LayoutOpeningStack (openingStackSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch(..), Fork, Role(..), Sides(..))
import Domain.Geometry (Units, fromInt)
import Domain.Primitive (upward)
import Domain.Slope (dimensions)
import Features.Layout.Fork (forkParts)
import Features.Layout.ForkArm (ArmLayout(..), stackDetails)
import Features.Layout.ForkHeights (Stacking, Settled, settledConjuncts)
import Features.Layout.ForkWritten (spacingOf)
import Features.Layout.Line (Measured)
import Features.Layout.Style (Style)
import Test.Deferred (deferred)
import Test.Features.LayoutReservedPlacements (boxFragment)
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

openingStackSpec ∷ Spec Unit
openingStackSpec = describe "printed stacks with an opening side" do
  for_ [ Opening, OpeningAndClosing ] threeLinesSpec
  it "retains the steep lattice and the inner floor after content shrinks"
    $ deferred \_ → do
        map facts (fourLines false) `shouldEqual`
          Right { fall: 21, offsets: map fromInt [ 0, 2656, 5312, 7980 ] }
        map facts (fourLines true) `shouldEqual`
          Right { fall: 56, offsets: map fromInt [ 0, 7175, 10716, 14336 ] }
  it "fits the opening arm after a shared modifier by exactly a hair"
    $ deferred \_ →
        sharedFit armWitness `shouldEqual` atHair 1528
  it "fits the lower content after a shared modifier by exactly a hair"
    $ deferred \_ →
        sharedFit (contentWitness "and" 2820) `shouldEqual` atHair 2680
  it "moves that fit when the label's depth changes the stack"
    $ deferred \_ →
        sharedFit (contentWitness "x" 1920) `shouldEqual` atHair 3580
  where
  atHair apex = Right
    ( Just
        { apex: fromInt apex, atApex: fromInt 100, oneUnitNearer: fromInt 99 }
    )

type Witness =
  { label ∷ String
  , top ∷ Int
  , bottom ∷ Int
  , right ∷ Int
  , forkEdge ∷ Int
  }

-- The modifier is placed at 400. In its band from y = 0 to 400, the
-- opening arm reaches left of the apex by 75 × 21 / 58, rounded
-- out to 28. The label and the lower tine are farther right.
armWitness ∷ Witness
armWitness = { label: "and", top: 100, bottom: 200, right: 1000, forkEdge: -28 }

-- At y = 4300 the lower box is the only part in the modifier's band.
-- It starts at the dash. "and" puts it 141 × 20 beyond the apex.
-- "x" gives 960 + 2 × 1521 = 4002, rounded to 4032, and 96 × 20.
contentWitness ∷ String → Int → Witness
contentWitness label forkEdge =
  { label, top: 4300, bottom: 4400, right: 5000, forkEdge }

-- Supply already measured content so each blocker occupies a known band.
-- The fork still places the branch, stacks the lines and fits the frame.
sharedFit
  ∷ Witness
  → Either String
      (Maybe { apex ∷ Units, atApex ∷ Units, oneUnitNearer ∷ Units })
sharedFit witness = do
  style ← checkedStyle fixtureSettings
  placed ← lmap show (forkParts (measures style) style fork)
  pure (separationAt <$> placed.outline.opening)
  where
  fork =
    { role: Primary
    , joinerRole: Connector
    , sides: Opening
    , first: conjunct
    , rest: NonEmptyArray.singleton { joiner: witness.label, conjunct }
    , correlative: Nothing
    , shared: [ shared ]
    }
  conjunct = { first: slotOf "a" [], rest: [] }
  shared = Slant { role: Secondary, word: "under", dependents: [ leaf ] }
  leaf = Slant { role: Secondary, word: "well", dependents: [] }
  measures style =
    { conjunct: measureLine style
    , roleOf: const Secondary
    , inPlace: false
    , shared: measureShared style
    }
  measureLine style _ index _ _ = Right (plan style index)
  measureShared style _ _ _ = Right
    (boxFragment style 0 witness.top witness.right witness.bottom)
  plan style index =
    { width: fromInt 6000, atWidth: const (Right (content style index)) }
  content style index =
    if index == 0 then pieceAt style 0 1 else pieceAt style 1200 2400
  pieceAt style top bottom =
    { fragment: boxFragment style 0 top 6000 bottom
    , gaps: []
    , words: Nothing
    , branches: []
    }
  separationAt apex =
    { apex, atApex: gap apex, oneUnitNearer: gap (apex <> fromInt (-1)) }
  gap apex = apex <> fromInt (witness.forkEdge - (witness.right + 400))

threeLinesSpec ∷ Sides → Spec Unit
threeLinesSpec sides = describe (show sides) do
  it "sets three bare lines at the least equal lattice gap" $ deferred \_ →
    map facts (threeLines sides Nothing) `shouldEqual`
      Right { fall: 56, offsets: map fromInt [ 0, 5488, 10976 ] }
  for_ [ 0, 1, 2 ] contentSpec
  where
  contentSpec index =
    it ("sets the least gap with content on line " <> show index)
      $ deferred \_ →
          map facts (threeLines sides (Just index)) `shouldEqual`
            Right { fall: 56, offsets: map fromInt [ 0, 7224, 14448 ] }

-- The gentle outer room is 2880 + 1521 + 175 = 4576, so two
-- gaps exceed 7.4 T. At the steep angle the outer room is 5461,
-- which rounds up to 5488. The deep box protrudes 7000 above and
-- below its line. Each neighbor requires a gap of 7000 + 75 + 100,
-- rounded up from 7175 to 7224 on the 56-unit lattice.
threeLines ∷ Sides → Maybe Int → Either String Settled
threeLines sides occupied = do
  style ← checkedStyle fixtureSettings
  let
    measured index = if occupied == Just index then tall else short style
    tall = piece style (-7000) 7000
    pieces = NonEmptyArray.cons' (measured 0) [ measured 1, measured 2 ]
  lmap show
    ( settledConjuncts (stackingOf style sides [ 2880, 2880 ]) false
        (const (Right pieces))
        pieces
    )

-- A gentle room of 960 + 1521 + 175 = 2656 fits on a gentle stack
-- of four without floors. With the tall second line, its offset must
-- reach 7175. In the steep round, the other two rooms are 3541 each
-- and 14257 rounds up to 14336. The later measurement removes the
-- tall box entirely. Only the inherited floor keeps line two at 7175.
fourLines ∷ Boolean → Either String Settled
fourLines withFloor = do
  style ← checkedStyle fixtureSettings
  let
    blank = short style
    second = if withFloor then piece style (-7000) 1 else blank
    initial = NonEmptyArray.cons' blank [ second, blank, blank ]
    after = NonEmptyArray.cons' blank [ blank, blank, blank ]
  lmap show
    ( settledConjuncts (stackingOf style Opening [ 960, 960, 960 ]) withFloor
        (const (Right after))
        initial
    )

facts ∷ Settled → { fall ∷ Int, offsets ∷ Array Units }
facts settled = { fall: (dimensions slope).fall, offsets }
  where
  { slope, offsets } = stackDetails settled.stack

short ∷ Style → Measured
short style = piece style 0 1

piece ∷ Style → Int → Int → Measured
piece style top bottom =
  { fragment: boxFragment style 0 top 400 bottom
  , gaps: []
  , words: Nothing
  , branches: []
  }

stackingOf ∷ Style → Sides → Array Int → Stacking
stackingOf style sides advances =
  { style
  , fork
  , arms: PrintArms
  , spacing: spacingOf style fork
  , written:
      { joiners: map label advances, correlative: Nothing, direction: upward }
  }
  where
  fork = forkOf sides (Array.drop 1 advances)
  label width =
    { text: "and"
    , size: { ascent: fromInt 1120, descent: mempty, advance: fromInt width }
    }

forkOf ∷ Sides → Array Int → Fork
forkOf sides otherGaps =
  { role: Primary
  , joinerRole: Connector
  , sides
  , first: conjunct
  , rest: NonEmptyArray.cons' gap (map (const gap) otherGaps)
  , correlative: Nothing
  , shared: []
  }
  where
  conjunct = { first: slotOf "a" [], rest: [] }
  gap = { joiner: "and", conjunct }
