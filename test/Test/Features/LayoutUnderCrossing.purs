-- | G4d across dividers: what a crossing phrase clears as it is raised,
-- | the widths the choice to cross compares, one choice for the whole
-- | line, a candidate with no solution, and a held clause. The fixed
-- | metric at 1600 and the reference settings, unless a spec says
-- | otherwise.
module Test.Features.LayoutUnderCrossing (layoutUnderCrossingSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Monoid (power)
import Domain.Diagram
  ( Branch
  , Diagram
  , Divider(..)
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Geometry (Units)
import Domain.Optimization.LineWidths (Clearance, Location(..))
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Line (MeasurePart)
import Features.Layout.LineStretch (StretchContent)
import Features.Layout.Style (Style)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.UnderChecks (stepsOfIn)
import Test.UnderFixtures
  ( Plan
  , drawnUnder
  , phrase
  , planned
  , plannedIn
  , plannedToday
  , plannedWith
  , refusingStart
  , refusingStartOf
  , slant
  , slotWith
  , subjectLine
  , todayMeasure
  )
import Test.UnderMeasures
  ( closeTakenLines
  , deepDividerSettings
  , keptGiven
  , readyOnlyIn
  )

layoutUnderCrossingSpec ∷ Spec Unit
layoutUnderCrossingSpec = describe "G4d phrases crossing dividers" do
  -- Today's line is 58919 wide, and has no close line. The crossing line
  -- is 37187 wide with its close line, which passes (3 x 37187 < 2 x
  -- 58919), and is not taken without it: with no close line on any
  -- line, today's line is kept.
  it "crosses only where the finished widths are short enough"
    $ deferred \_ →
        { finished: map2 deeperFirst (planned longObject)
            (plannedToday longObject)
        , beforeClose: map2 deeperFirst
            (plannedWith refusingStart none longObject)
            (plannedWith (refusingStartOf todayMeasure) none longObject)
        }
          `shouldEqual` { finished: Right true, beforeClose: Right false }
  -- Here the subject divider reaches below "in"'s object at its own step,
  -- and nothing else stands near it.
  it "raises a crossing phrase only as far as the divider lets it"
    $ deferred \_ →
        map2 crossedShorter (deepPlanned lineMeasure dividerOnly)
          (deepPlanned todayMeasure dividerOnly)
          `shouldEqual` Right { deeper: true, shorter: true }
  it "raises a crossing phrase clear of a stretch beyond the next"
    $ deferred \_ →
        map2 crossedShorter (planned beyondNext) (plannedToday beyondNext)
          `shouldEqual` Right { deeper: true, shorter: true }
  -- "in" crossing alone would be taken, "on" crossing alone would not;
  -- the line takes both.
  it "crosses with every phrase that may, or none" $ deferred \_ →
    { both: map2 bothDeeper (planned twoCrossing) (plannedToday twoCrossing)
    , firstAlone: map2 deeperFirst
        (plannedWith (readyOnlyIn 0) none twoCrossing)
        (plannedToday twoCrossing)
    , secondAlone: map2 eq (plannedWith (readyOnlyIn 1) none twoCrossing)
        (plannedToday twoCrossing)
    }
      `shouldEqual`
        { both: Right true, firstAlone: Right true, secondAlone: Right true }
  -- Today's line takes its close line on both lines, so the line given
  -- is not the ordinary line; on the second, crossing has none either.
  it "keeps the line given when a candidate has no solution" $ deferred \_ →
    map keptWhenUnsolvable closeTakenLines
      `shouldEqual` Array.replicate 2 { kept: Right true, close: Right true }
  it "keeps a closing conjunct's line holding a clause as it is"
    $ deferred \_ →
        { held: map stepsOfIn (drawnUnder (onConjunct true))
        , control: map stepsOfIn (drawnUnder (onConjunct false))
        }
          `shouldEqual`
            { held: map firstStep (plannedToday within)
            , control: map firstStep (planned within)
            }
  where
  none = const []

-- | The line planned with the subject divider reaching deep below it.
deepPlanned
  ∷ (Style → Role → MeasurePart) → Diagram → Either String Plan
deepPlanned measuring diagram =
  plannedIn (deepDividerSettings unit) measuring (const []) diagram

-- | The function on both lines, if both were planned.
map2
  ∷ ∀ a b c. (a → b → c) → Either String a → Either String b → Either String c
map2 combined first second = combined <$> first <*> second

-- | "s" with "in atmosphere" and "on y", before "v".
within ∷ Diagram
within = subjectLine (Plain (slotWith "s" pair)) [ Plain (slotWith "v" []) ]

pair ∷ Array Branch
pair = [ phrase "in" "atmosphere", phrase "on" "y" ]

-- | Each slot with one phrase at most, the object's word 33 letters
-- | long, so that only the crossing line's close line makes it short
-- | enough to cross.
longObject ∷ Diagram
longObject = longOf 33

longOf ∷ Int → Diagram
longOf = longOf2 12

longOf2 ∷ Int → Int → Diagram
longOf2 m n = longOf3 m 12 n

longOf3 ∷ Int → Int → Int → Diagram
longOf3 m k n = subjectLine (Plain (slotWith "s" [ phrase "in" (power "x" m) ]))
  [ Plain (slotWith "v" [ phrase "on" (power "y" k) ])
  , Plain (slotWith (power "o" n) [ slant "p", slant "q", slant "r" ])
  ]

-- | "in" reaching under the long verb alone, "on y" past it.
dividerOnly ∷ Diagram
dividerOnly = subjectLine (Plain (slotWith "s" [ phrase "in" (power "x" 24) ]))
  [ Plain (slotWith (power "v" 30) [])
  , Plain (slotWith "o" [ phrase "on" "y" ])
  ]

-- | "in" reaching past the short verb to the object's phrase.
beyondNext ∷ Diagram
beyondNext = subjectLine (Plain (slotWith "s" [ phrase "in" (power "x" 12) ]))
  [ Plain (slotWith "v" [])
  , Plain (slotWith "o" [ phrase "on" "y" ])
  ]

twoCrossing ∷ Diagram
twoCrossing = subjectLine
  (Plain (slotWith "s" [ phrase "in" (power "x" 16) ]))
  [ Plain (slotWith "v" [ phrase "on" (power "y" 4) ])
  , Plain (slotWith "o" [ phrase "at" "z" ])
  ]

-- | A predicate of two conjuncts, the second "v" with "in atmosphere"
-- | and "on y" and an object "towns", holding a relative clause if asked.
onConjunct ∷ Boolean → Diagram
onConjunct held = subjectLine (Plain (slotWith "we" [])) [ Forked fork ]
  where
  fork =
    { role: Primary
    , joinerRole: Connector
    , sides: OpeningAndClosing
    , first: { first: slotWith "hear" [], rest: [] }
    , rest: NonEmptyArray.singleton
        { joiner: "or"
        , conjunct:
            { first: slotWith "v" pair
            , rest: [ { divider: DirectObject Primary, slot: Plain object } ]
            }
        }
    , correlative: Nothing
    , shared: []
    }
  object
    | held = holdingGrew
    | otherwise = towns
  towns = slotWith "towns" []
  holdingGrew = towns { clauses = [ grew ] }
  grew =
    { role: Secondary
    , first: Plain ((slotWith "that" []) { port = LineEnd })
    , rest:
        [ { divider: SubjectPredicate Secondary
          , slot: Plain (slotWith "grew" [])
          }
        ]
    }

-- | Whether the line planned under a frame whose rows have no solution
-- | once any branch hangs otherwise than today is today's line, and
-- | narrower than the ordinary line.
keptWhenUnsolvable
  ∷ Diagram → { kept ∷ Either String Boolean, close ∷ Either String Boolean }
keptWhenUnsolvable diagram = keptGiven diagram do
  today ← plannedToday diagram
  plannedWith lineMeasure (unsolvableUnless today.junctions) diagram

-- | No rows while the parts' junctions are today's; otherwise a row on a
-- | boundary the line does not have, which no placement meets.
unsolvableUnless ∷ Array Units → Array StretchContent → Array Clearance
unsolvableUnless today contents
  | Array.concatMap (_.part.fragment.junctions) contents == today = []
  | otherwise = [ unmet ]
      where
      unmet = { first: Boundary 0, last: Boundary 99, bound: BigInt.fromInt 1 }

firstStep ∷ Plan → Maybe Units
firstStep plan = Array.head plan.junctions

deeperFirst ∷ Plan → Plan → Boolean
deeperFirst found today = firstStep found > firstStep today

bothDeeper ∷ Plan → Plan → Boolean
bothDeeper found today = deeperFirst found today
  && Array.index found.junctions 1 > Array.index today.junctions 1

-- | Whether the first phrase hangs deeper than today, and the line is
-- | less than four sevenths as long.
crossedShorter ∷ Plan → Plan → { deeper ∷ Boolean, shorter ∷ Boolean }
crossedShorter found today =
  { deeper: deeperFirst found today
  , shorter: BigInt.fromInt 7 * found.width < BigInt.fromInt 4 * today.width
  }
