-- | The common room is visible on the lines of a bare closing fork.
module Test.Features.LayoutClosingGaps (closingGapsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Traversable (traverse)
import Domain.Diagram
  ( Branch(..)
  , Baseline
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Primitive (Drawing, Pattern(..), Primitive(..), strokePattern)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.ConnectorChecks (crossingFaults)
import Test.DrawingChecks (clearanceFaults)
import Test.ForkReading
  ( closingArms
  , joinersOf
  , labelNamed
  , levelSolid
  , segmentsOf
  , xOf
  , yOf
  )
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (drawnDiagram, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

closingGapsSpec ∷ Spec Unit
closingGapsSpec = describe "closing fork gaps in the drawing" do
  it "uses the largest room for four and five bare lines" $ deferred \_ → do
    -- The longest label has advance 2880, with d = 2406 and c = 175.
    -- The depth from 5461-unit gaps rounds up to 16464 or 21952.
    bareFour unit `shouldEqual` pure (Just (map big [ 5461, 5461, 5542 ]))
    bareFive unit `shouldEqual` pure (Just (map big [ 5461, 5461, 5461, 5569 ]))
  it "keeps the middle line exactly at the apex with content on any line"
    $ deferred \_ →
        map middleOnApex [ Nothing, Just 0, Just 1, Just 2 ]
          `shouldEqual` Array.replicate 4 (pure (Just true))
  it "slides both end labels to the same exact clearance from their corners"
    $ deferred \_ →
        map endClearances
          (drawnDiagram fixtureSettings (forkOf "and" [ "x" ] Nothing))
          `shouldEqual` pure (Just { first: big 2406, last: big 2406 })
  it "places a relative clause and its connector clear of three even lines"
    $ deferred \_ →
        map relativeFacts
          ( drawnDiagram fixtureSettings
              (addRelative (forkOf "and" [ "and" ] Nothing))
          )
          `shouldEqual` pure { apex: Just true, faults: [], connectors: 1 }
  where
  bareFour _ = map (gapsOf [ "a", "b", "c", "d" ])
    (drawnDiagram fixtureSettings (forkOf "and" [ "or", "x" ] Nothing))
  bareFive _ = map (gapsOf [ "a", "b", "c", "d", "e" ])
    (drawnDiagram fixtureSettings (forkOf "and" [ "or", "x", "x" ] Nothing))
  middleOnApex content = map meetsApex
    (drawnDiagram fixtureSettings (forkOf "x" [ "and" ] content))

-- | At a steep common gap of 5488, the centered clearances are 1304
-- | and 2264. Both labels need 2406: their far edge is 1258 from the
-- | joiner and their normal clearance includes the 75-unit arm stroke.
endClearances ∷ Drawing → Maybe { first ∷ BigInt, last ∷ BigInt }
endClearances drawing = do
  joiner ← Array.head (joinersOf drawing)
  first ← labelNamed "and" drawing
  last ← labelNamed "x" drawing
  pure
    { first: yOf first.start - yOf joiner.from
    , last: yOf joiner.to - yOf last.start - big 960
    }

relativeFacts
  ∷ Drawing → { apex ∷ Maybe Boolean, faults ∷ Array String, connectors ∷ Int }
relativeFacts drawing =
  { apex: meetsApex drawing
  , faults: clearanceFaults referenceMetrics fixtureSettings.textGap drawing
      <> Array.concatMap faultsOf connectors
  , connectors: Array.length connectors
  }
  where
  connectors = Array.filter isConnector (segmentsOf drawing)
  isConnector segment = strokePattern segment.stroke /= Solid
    && xOf segment.from /= xOf segment.to
    && yOf segment.from /= yOf segment.to
  faultsOf connector = crossingFaults referenceMetrics connector
    (Array.filter (_ /= SegmentPrimitive connector) drawing.primitives)

addRelative ∷ Diagram → Diagram
addRelative (ClauseDiagram clause) = ClauseDiagram clause
  { first = attached clause.first }
  where
  attached (Forked fork) = Forked fork { first = hangs fork.first }
  attached part = part
  hangs conjunct = conjunct
    { first = conjunct.first { clauses = [ relative ] } }

relative ∷ Baseline
relative =
  { role: Secondary
  , first: Plain ((slotOf "who" []) { port = LineEnd })
  , rest:
      [ { divider: SubjectPredicate Secondary, slot: Plain (slotOf "sang" []) }
      ]
  }

-- | The middle line carrying b is level with both meeting arm endpoints.
meetsApex ∷ Drawing → Maybe Boolean
meetsApex drawing = do
  height ← heightOf drawing "b"
  case closingArms drawing of
    [ upper, lower ] → holds height upper lower
    _ → Nothing
  where
  holds height upper lower = Just
    (height == yOf upper.to && upper.to == lower.to)

gapsOf ∷ Array String → Drawing → Maybe (Array BigInt)
gapsOf words drawing = do
  heights ← traverse (heightOf drawing) words
  pure (Array.zipWith (-) (Array.drop 1 heights) heights)

heightOf ∷ Drawing → String → Maybe BigInt
heightOf drawing word = do
  label ← labelNamed word drawing
  line ← Array.find (under label.start) (levelSolid drawing)
  pure (yOf line.from)
  where
  under start line = yOf line.from == yOf start + big 400
    && xOf line.from <= xOf start
    && xOf start <= xOf line.to

forkOf ∷ String → Array String → Maybe Int → Diagram
forkOf firstJoiner otherJoiners content = ClauseDiagram
  { role: Primary
  , first: Forked
      { role: Primary
      , joinerRole: Connector
      , sides: Closing
      , first: conjunct 0 "a"
      , rest: NonEmptyArray.cons' (joined 0 firstJoiner)
          (Array.mapWithIndex further otherJoiners)
      , shared: []
      , correlative: Nothing
      }
  , rest:
      [ { divider: SubjectPredicate Primary, slot: Plain (slotOf "run" []) } ]
  }
  where
  further index = joined (index + 1)
  joined index joiner =
    { joiner, conjunct: conjunct (index + 1) (wordAt index) }
  wordAt index = fromMaybe "e" (Array.index [ "b", "c", "d" ] index)
  conjunct index text =
    { first: (slotOf text []) { branches = branches index }, rest: [] }
  branches index = if content == Just index then [ modifier ] else []
  modifier = Slant { role: Secondary, word: "extraordinary", dependents: [] }

big ∷ Int → BigInt
big = BigInt.fromInt
