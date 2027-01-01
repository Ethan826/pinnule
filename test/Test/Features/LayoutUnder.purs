-- | G4d: an earlier phrase passing under a later one, where that
-- | shortens the line (*Key* pp. 43 to 58), with the fixed metric at
-- | 1600 and the reference settings. Today's line is the same line with
-- | no phrase made ready to move (`Test.UnderFixtures.plannedToday`).
module Test.Features.LayoutUnder (layoutUnderSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Foldable (or)
import Data.Maybe (Maybe(..))
import Data.Monoid (power)
import Domain.Diagram (Diagram, Part(..), Role(..), Sides(..))
import Domain.Geometry (fromInt)
import Domain.Optimization.LineWidths (Location(..))
import Features.Layout.Branch (lineMeasure)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Features.LayoutUnderBound (layoutUnderBoundSpec)
import Test.Features.LayoutUnderLayerForks (layoutUnderLayerForksSpec)
import Test.Features.LayoutUnderLayers (layoutUnderLayersSpec)
import Test.Features.LayoutUnderReserved (layoutUnderReservedSpec)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.UnderChecks (clearAndHigher, stepsOfIn)
import Test.UnderFixtures
  ( Plan
  , drawnUnder
  , phrase
  , planned
  , plannedToday
  , plannedWith
  , refusingLowered
  , refusingStart
  , relativeOf
  , slant
  , slotWith
  , subjectLine
  , todayMeasure
  )
import Test.UnderMeasures (closeTakenLines, keptGiven)

-- | These specs, then those of the bound on crossing, of the three
-- | layers, and of what a later part reserves.
layoutUnderSpec ∷ Spec Unit
layoutUnderSpec = do
  passingSpec
  layoutUnderBoundSpec
  layoutUnderLayersSpec
  layoutUnderLayerForksSpec
  layoutUnderReservedSpec

passingSpec ∷ Spec Unit
passingSpec = describe "G4d an earlier phrase passing under" do
  it "passes the earlier of two phrases under the later, the line shorter"
    $ deferred \_ →
        map2 passedUnder (planned within) (plannedToday within)
          `shouldEqual` Right
            { shorter: true, firstDeeper: true, secondKept: true }
  it "draws the phrase passed under clear, and one step higher not"
    $ deferred \_ →
        map clearAndHigher (drawnUnder within)
          `shouldEqual` Right
            { faults: [], fits: Just { drawn: true, higher: false } }
  it "keeps level two phrases that have room" $ deferred \_ →
    map2 eq (planned roomy) (plannedToday roomy) `shouldEqual` Right true
  -- A frame row makes both lines 100000 wide, so the candidate, which
  -- differs from today's line, is no shorter.
  it "keeps the line given when a candidate as wide differs" $ deferred \_ →
    { kept: map2 eq (plannedWith lineMeasure wide within)
        (plannedWith todayMeasure wide within)
    , differs: map2 (/=) (planned within) (plannedToday within)
    }
      `shouldEqual` { kept: Right true, differs: Right true }
  -- The last stays at its own step, 84; the second clears it at 127,
  -- and the first clears the second as raised, at 170.
  it "raises each of three phrases to its step" $ deferred \_ →
    map _.junctions (planned three)
      `shouldEqual` Right (map fromInt [ 170, 127, 84 ])
  it "passes a phrase under a plain modifier alone" $ deferred \_ →
    map2 deeperFirst (planned beforeSlant) (plannedToday beforeSlant)
      `shouldEqual` Right true
  it "crosses the divider when moving within the stretch is not taken"
    $ deferred \_ →
        map2 crossed (planned crossing) (plannedToday crossing)
          `shouldEqual` Right { deeper: true, sevenFourths: true }
  -- Today's line takes its close line on both lines, so the line given
  -- is not the ordinary line; on the second, crossing fails too.
  it "keeps the line given when a candidate fails to measure"
    $ deferred \_ →
        map keptWhenRefused closeTakenLines
          `shouldEqual` Array.replicate 2
            { kept: Right true, close: Right true }
  it "passes a phrase under on a conjunct's line as on the clause's"
    $ deferred \_ →
        map stepsOfIn
          ( drawnUnder
              (subjectLine (Plain (slotWith "x" [])) [ Forked forkOfPair ])
          )
          `shouldEqual` map (_.junctions >>> Array.head) (planned within)
  it "passes a phrase under on a relative clause's line" $ deferred \_ →
    map stepsOfIn (drawnUnder (subjectLine (Plain holdingPair) predicate))
      `shouldEqual` map (_.junctions >>> Array.head) (planned within)
  -- "in", the subject's last modifier, crosses the divider under "qq";
  -- refusing the close line's start leaves the line wider, 7253 for 4387.
  it "keeps a moved phrase's step in the first slot on the close line"
    $ deferred \_ →
        { closeTaken: map2 wider
            (plannedWith refusingStart noRows underModifier)
            (planned underModifier)
        , kept: map2 deeperFirst (planned underModifier)
            (plannedToday underModifier)
        }
          `shouldEqual` { closeTaken: Right true, kept: Right true }
  where
  predicate = [ Plain (slotWith "v" []) ]
  pair = [ phrase "in" "atmosphere", phrase "on" "y" ]
  forkOfPair =
    { role: Primary
    , joinerRole: Connector
    , sides: Opening
    , first: { first: slotWith "s" pair, rest: [] }
    , rest: NonEmptyArray.singleton
        { joiner: "and", conjunct: { first: slotWith "t" [], rest: [] } }
    , correlative: Nothing
    , shared: []
    }
  holdingPair = (slotWith "s" [])
    { clauses = [ relativeOf (slotWith "w" pair) ] }
  noRows = const []
  wide _ =
    [ { first: Boundary 0, last: Boundary 2, bound: BigInt.fromInt 100000 } ]

-- | The function on both lines, if both were planned.
map2
  ∷ ∀ a b c. (a → b → c) → Either String a → Either String b → Either String c
map2 combined first second = combined <$> first <*> second

-- | "s" with "in atmosphere" and "on y", before "v".
within ∷ Diagram
within = subjectLine
  (Plain (slotWith "s" [ phrase "in" "atmosphere", phrase "on" "y" ]))
  [ Plain (slotWith "v" []) ]

-- | A subject whose word is far longer than its two phrases reach, so
-- | that passing one under the other cannot shorten its stretch.
roomy ∷ Diagram
roomy = subjectLine
  ( Plain
      ( slotWith "entertainmententertainmententertainment"
          [ phrase "in" "atmosphere", phrase "on" "y" ]
      )
  )
  [ Plain (slotWith "v" []) ]

three ∷ Diagram
three = subjectLine
  ( Plain
      ( slotWith "s"
          [ phrase "in" "atmosphere", phrase "on" "yonder", phrase "at" "z" ]
      )
  )
  [ Plain (slotWith "v" []) ]

beforeSlant ∷ Diagram
beforeSlant = subjectLine
  (Plain (slotWith "s" [ phrase "in" "atmosphere", slant "very" ]))
  [ Plain (slotWith "v" []) ]

-- | Each slot with one phrase at most, and none after it in its own
-- | stretch, so that a phrase can move only by crossing a divider.
crossing ∷ Diagram
crossing = subjectLine (Plain (slotWith "s" [ phrase "in" "xxxxxxxxxxxx" ]))
  [ Plain (slotWith "v" [ phrase "on" "yyyyyyyyyyyy" ])
  , Plain (slotWith "o" [ slant "p", slant "q", slant "r" ])
  ]

-- | "in" on a word of 20 x's, crossing under the verb's one modifier.
underModifier ∷ Diagram
underModifier = subjectLine
  (Plain (slotWith "s" [ phrase "in" (power "x" 20) ]))
  [ Plain (slotWith "v" [ slant "qq" ]) ]

-- | Whether the line planned refusing every measuring that lowers a
-- | branch is today's, and narrower than the ordinary line.
keptWhenRefused
  ∷ Diagram → { kept ∷ Either String Boolean, close ∷ Either String Boolean }
keptWhenRefused diagram =
  keptGiven diagram (plannedWith refusingLowered (const []) diagram)

passedUnder
  ∷ Plan
  → Plan
  → { shorter ∷ Boolean, firstDeeper ∷ Boolean, secondKept ∷ Boolean }
passedUnder found today =
  { shorter: found.width < today.width
  , firstDeeper: Array.index found.junctions 0 > Array.index today.junctions 0
  , secondKept: Array.index found.junctions 1 == Array.index today.junctions 1
  }

wider ∷ Plan → Plan → Boolean
wider first second = first.width > second.width

deeperFirst ∷ Plan → Plan → Boolean
deeperFirst found today =
  Array.index found.junctions 0 > Array.index today.junctions 0

-- | Whether some phrase hangs deeper than today, and the line is less
-- | than four sevenths as long.
crossed ∷ Plan → Plan → { deeper ∷ Boolean, sevenFourths ∷ Boolean }
crossed found today =
  { deeper: or (Array.zipWith (>) found.junctions today.junctions)
  , sevenFourths: BigInt.fromInt 7 * found.width < BigInt.fromInt 4 *
      today.width
  }
