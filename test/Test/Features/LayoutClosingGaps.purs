-- | The common room is visible on the lines of a bare closing fork.
module Test.Features.LayoutClosingGaps (closingGapsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (for_)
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
import Test.OpeningForkReading (openingTriangle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

closingGapsSpec ∷ Spec Unit
closingGapsSpec = describe "closing fork gaps in the drawing" do
  for_ [ Opening, OpeningAndClosing ] openingGaps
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

openingGaps ∷ Sides → Spec Unit
openingGaps sides = describe (show sides <> " gaps") do
  it "uses one room for four or five bare lines" $ deferred \_ → do
    -- The steep room is 2880 + 2406 + 175. The even final depth
    -- rounds up to 16464 or 21952.
    bare [ "a", "b", "c", "d" ] [ "or", "x" ] `shouldEqual`
      pure (Just (map big [ 5461, 5461, 5542 ]))
    bare [ "a", "b", "c", "d", "e" ] [ "or", "x", "x" ] `shouldEqual`
      pure (Just (map big [ 5461, 5461, 5461, 5569 ]))
  it "keeps the middle line at the apex with content on each line"
    $ deferred \_ →
        map middle [ Nothing, Just 0, Just 1, Just 2 ] `shouldEqual`
          Array.replicate 4 (pure (Just true))
  it "slides the first and last labels to the exact arm clearance"
    $ deferred \_ →
        map openingClearances (draw "and" [ "x" ] Nothing) `shouldEqual`
          pure (Just { first: big 2406, last: big 2406 })
  where
  draw first rest content = drawnDiagram fixtureSettings
    (forkOn sides first rest content)
  bare words rest = map (gapsOf words) (draw "and" rest Nothing)
  middle content = map openingMiddle (draw "x" [ "and" ] content)
  openingMiddle drawing = do
    height ← heightOf drawing "b"
    joiner ← Array.head (joinersOf drawing)
    apex ← openingTriangle drawing joiner
    pure
      ( height == yOf apex
          && big 2 * height == yOf joiner.from + yOf joiner.to
      )

openingClearances ∷ Drawing → Maybe { first ∷ BigInt, last ∷ BigInt }
openingClearances drawing = do
  joiner ← Array.head (joinersOf drawing)
  first ← labelNamed "and" drawing
  last ← labelNamed "x" drawing
  pure
    { first: yOf first.start - yOf joiner.from - big 2880
    , last: yOf joiner.to - yOf last.start
    }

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
forkOf = forkOn Closing

forkOn ∷ Sides → String → Array String → Maybe Int → Diagram
forkOn sides firstJoiner otherJoiners content = ClauseDiagram
  { role: Primary
  , first: Forked
      { role: Primary
      , joinerRole: Connector
      , sides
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
