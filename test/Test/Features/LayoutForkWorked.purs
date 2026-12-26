-- | Forks worked to the unit (P2-T04 review round 2, F3 and F4), with the
-- | fixed metric at the reference settings.
-- |
-- | C17: each apex, the predicate's closing one included, each divider
-- | and each joiner stands where `Test.ForkWorking` works it from the
-- | rules, read from the drawing's primitives alone.
-- |
-- | C19: each inner conjunct's line, found by its word, has no arm and
-- | ends at its own fork's joiner, the subject's on the joiner's left,
-- | the object's on its right; each outer one has one arm.
module Test.Features.LayoutForkWorked (layoutForkWorkedSpec) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Maybe (Maybe(..), maybe)
import Domain.Geometry (fromInt, toBigInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Corner, Drawing, Label, Segment)
import Effect.Aff (Aff)
import Features.Layout.Style (settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CompoundAnalyses (everyStalk, jamesAndJohn)
import Test.Deferred (deferred)
import Test.ForkReading
  ( closingArms
  , cornersOf
  , crossingUprights
  , joinersOf
  , labelNamed
  , levelSolid
  , standingUprights
  , xOf
  , yOf
  )
import Test.ForkWorking (C17, c17Worked)
import Test.LayoutFixtures (drawn)
import Test.OpeningForkReading (openingApexes, openingArms)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutForkWorkedSpec ∷ Spec Unit
layoutForkWorkedSpec = describe "Features.Layout, forks worked to the unit" do
  it "C17: places each apex, divider and joiner as worked" $ deferred \_ →
    withFirst jamesAndJohn \drawing →
      c17Read drawing `shouldEqual` c17Worked
  it "C19: ends each inner line at its own fork's joiner, with no arm"
    $ deferred \_ →
        withFirst everyStalk \drawing →
          c19Lines drawing `shouldEqual` c19Expected

-- | The analysis drawn at the reference settings, its first alternative.
withFirst ∷ Analysis → (Drawing → Aff Unit) → Aff Unit
withFirst analysis use =
  either fail useFirst (drawn (settingsAt (fromInt 1600)) analysis)
  where
  useFirst drawings = maybe (fail "no drawing") use (Array.head drawings)

-- | C17's parts read from the drawing: the subject's arms close into its
-- | apex, the predicate's lower closing arm rises to its closing apex,
-- | and the predicate's and the object's upper arms rise from their
-- | opening apexes, in that order.
c17Read ∷ Drawing → C17
c17Read drawing =
  { subjectApex: only (Array.take 1 closing)
  , subjectDivider: only (map (xOf <<< _.from) (crossingUprights drawing))
  , predicateOpening: only (Array.take 1 opening)
  , predicateClosing: only (Array.drop 1 closing)
  , objectDivider: only (map (xOf <<< _.from) (standingUprights drawing))
  , objectOpening: only (Array.drop 1 opening)
  , joiners: Array.sortWith _.x (map joinerOf (joinersOf drawing))
  }
  where
  opening = Array.sort (map xOf (openingApexes drawing))
  closing = Array.sort (Array.nub (map (xOf <<< _.to) (closingArms drawing)))
  joinerOf segment =
    { x: xOf segment.from, top: yOf segment.from, bottom: yOf segment.to }

-- | The one value of a list whose values are all equal, otherwise −1.
only ∷ Array BigInt → BigInt
only values = case Array.nub values of
  [ value ] → value
  _ → BigInt.fromInt (-1)

-- | A C19 conjunct's word, how many arms turn from its line, and whether
-- | its line ends at its own fork's joiner.
type ConjunctLine = { word ∷ String, arms ∷ Int, atJoiner ∷ Boolean }

c19Expected ∷ Array ConjunctLine
c19Expected =
  [ closing "stalk"
  , inner "bud"
  , inner "flower"
  , closing "seed"
  , closing "figure"
  , inner "proportion"
  , closing "harmony"
  ]
  where
  closing word = { word, arms: 1, atJoiner: true }
  inner word = { word, arms: 0, atJoiner: true }

-- | The subject's lines end at its joiner on the right, the object's
-- | start at its joiner on the left.
c19Lines ∷ Drawing → Array ConjunctLine
c19Lines drawing = map (lineFacts drawing subjectEnd) subjectWords
  <> map (lineFacts drawing objectEnd) objectWords
  where
  subjectWords = [ "stalk", "bud", "flower", "seed" ]
  objectWords = [ "figure", "proportion", "harmony" ]
  joiners = Array.sort (map (xOf <<< _.from) (joinersOf drawing))
  endsAt index x = Array.index joiners index == Just x
  subjectEnd segment = endsAt 0 (xOf segment.to)
  objectEnd segment = endsAt 1 (xOf segment.from)

-- | The conjunct's line under its word: how many arms turn from it, and
-- | whether a level stroke of it ends where its fork's joiner stands.
lineFacts ∷ Drawing → (Segment → Boolean) → String → ConjunctLine
lineFacts drawing atJoiner word =
  maybe missing facts (labelNamed word drawing)
  where
  missing = { word, arms: -1, atJoiner: false }
  facts label =
    { word
    , arms: Array.length (Array.filter (armOn label) (cornersOf drawing))
        + Array.length (Array.filter (lightOn label) (closingArms drawing))
        + Array.length (Array.filter (opensOn label) (openingArms drawing))
    , atJoiner: Array.any (atJoiner && under label) (levelSolid drawing)
    }
  lightOn label arm = Array.any (endsAtArm label arm) (levelSolid drawing)
  endsAtArm label arm segment = segment.to == arm.from && under label segment
  opensOn label arm = Array.any (startsAtArm label arm) (levelSolid drawing)
  startsAtArm label arm segment = segment.from == arm.to && under label segment

-- | Whether the level segment is the line the label stands on.
under ∷ Label → Segment → Boolean
under label segment = yOf segment.from == lineUnder label
  && xOf segment.from <= xOf label.start
  && xOf label.start <= xOf segment.to

-- | Whether the corner turns from the label's line to y = 0: an arm.
armOn ∷ Label → Corner → Boolean
armOn label corner = yOf corner.corner == lineUnder label
  && (yOf corner.from == zero || yOf corner.to == zero)
  && least <= xOf label.start
  && xOf label.start <= greatest
  where
  least = min (xOf corner.from) (xOf corner.to)
  greatest = max (xOf corner.from) (xOf corner.to)

-- | The y of the line a label stands on, the text gap below it.
lineUnder ∷ Label → BigInt
lineUnder label = yOf label.start + textGap
  where
  textGap = toBigInt (settingsAt (fromInt 1600)).textGap
