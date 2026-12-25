-- | Deep contours and a closing fork's line extension (G2d rulings
-- | 4 and 8), read from the completed drawing in the fixed metric.
module Test.Features.LayoutCenteredExtensions (centeredExtensionsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, note)
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Primitive (Drawing)
import Domain.Geometry (Offset(..), displace, fromInt)
import Features.Layout.Branch (partFragment)
import Features.Layout.ClauseLevel (clauseLevel)
import Features.Layout.Line (lineOf)
import Features.Layout.PortRun (runOnTo)
import JS.BigInt as BigInt
import JS.BigInt (BigInt)
import Test.Deferred (deferred)
import Test.Features.LayoutClosingRows (closingRowsSpec)
import Test.Features.LayoutClosingLabels (closingLabelsSpec)
import Test.Features.LayoutClosingPlacement (closingPlacementSpec)
import Test.Features.LayoutClosingHeights (closingHeightsSpec)
import Test.CompoundAnalyses (formsAndKinds)
import Test.DrawingShapes (labelOf)
import Test.ForkReading (closingArms, joinersOf, levelSolid, xOf, yOf)
import Test.LayoutDiagrams
  ( clause
  , slotOf
  , isLevel
  , isUpright
  , segmentsOf
  , labelsOf
  )
import Test.LayoutFixtures (checkedStyle, drawn, drawnDiagram, fixtureSettings)
import Test.RelativeAnalyses (manWhoKnowsAndWoman)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

centeredExtensionsSpec ∷ Spec Unit
centeredExtensionsSpec = describe "G2d long and extended stretches" do
  closingRowsSpec
  closingLabelsSpec
  closingPlacementSpec
  closingHeightsSpec
  it "grows the verb stretch when a deep subject phrase reaches the object"
    $ deferred \_ → do
        map deepWidths (drawnDiagram fixtureSettings deepPhraseLine)
          `shouldEqual` pure (Just (map BigInt.fromInt [ 6049, 9121, 4000 ]))
  it "centers the short conjunct's word on the common closing span"
    $ deferred \_ → do
        map heldShort (drawnDiagram fixtureSettings closingForkLine)
          `shouldEqual` pure (Just true)
  it "puts the closing joiner on the common span's corners"
    $ deferred \_ → do
        map closingSpans (drawnDiagram fixtureSettings closingForkLine)
          `shouldEqual` pure (Just true)
  it "uses equal arm runs from the closing span"
    $ deferred \_ → do
        map equalRuns (drawnDiagram fixtureSettings closingForkLine)
          `shouldEqual` pure (Just true)
  it "places the conjunction's ink a hair beyond the joiner's stroke"
    $ deferred \_ → do
        map inkInset (drawnDiagram fixtureSettings closingForkLine)
          `shouldEqual` pure (Just (BigInt.fromInt 138))
  it "keeps the upper phrase inside the joiner and lets the last run on"
    $ deferred \_ → do
        map (Array.head >=> phraseWalls) (drawn fixtureSettings formsAndKinds)
          `shouldEqual` pure (Just true)
  it "keeps the upper conjunct's placed clause inside the joiner"
    $ deferred \_ → do
        map (Array.head >=> clauseWall)
          (drawn fixtureSettings manWhoKnowsAndWoman)
          `shouldEqual` pure (Just true)
  it "keeps the solved line's words when its terminal port runs farther"
    $ deferred \_ → portExtended unit `shouldEqual` pure true

-- | Use the same solved clause level and PortRun as a relative clause.
-- | The extra 1000 units are a test run, so the terminal label's advance
-- | midpoint must stay where the solve put it (G2d ruling 8).
portExtended ∷ Unit → Either String Boolean
portExtended _ = do
  style ← checkedStyle fixtureSettings
  measured ← lmap show
    ( lineOf style Secondary
        (const (partFragment style Secondary))
        (Plain (slotOf "s" []))
        rest
    )
  level ← lmap show (clauseLevel style Secondary measured)
  port ← note "missing port" (Array.head level.ports)
  let moved = displace port (Offset { x: fromInt 1000, y: mempty })
  extended ← lmap show (runOnTo style level port moved)
  pure
    ( port == level.anchors.right && extended.anchors.right == moved
        && labels level == labels extended
    )
  where
  rest =
    [ { divider: SubjectPredicate Secondary
      , slot: Plain ((slotOf "which" []) { port = LineEnd })
      }
    ]
  labels fragment = Array.mapMaybe labelOf fragment.primitives

deepPhraseLine ∷ Diagram
deepPhraseLine = clause (withPhrase "dog" "Mediterranean")
  (slotOf "sees" [])
  [ withPhrase "cat" "room" ]
  where
  withPhrase word object = (slotOf word [])
    { branches =
        [ Phrase
            { role: Secondary
            , preposition: "in"
            , dependents: []
            , object: Plain (slotOf object [])
            , phraseDependents: []
            }
        ]
    }

-- | E1 as a sentence. The subject's 2880 advance and centered slant
-- | need 1440 + 2850 + 175 on the right in the divider's last band,
-- | giving width 6049 (as LayoutComposition) and attachment 3024.
-- | The phrase's 84 steps reach 2772 across and 4704 down. Its word
-- | starts another 400 across, advances 12480, and begins 1280 above
-- | y = 4704 - 363, in band 7 (2800 to 3200). The opposing slant's
-- | left end in that band, relative to its attachment, rounds down
-- | from 2800 × 33/56 - 75 × 65/112 to 1606. Thus the attachments
-- | need 2772 + 400 + 12480 + 100 - 1606 = 14146 apart. The last
-- | stretch's 4000 width puts its attachment 2000 from its start;
-- | its divider stands at 3024 + 14146 - 2000 = 15170. The middle
-- | stretch is 9121, greater than its own 4960. Growing it attains
-- | the full clearance per unit, and the tie favors the least first
-- | width. The solve does not grow the object stretch.
deepWidths ∷ Drawing → Maybe (Array BigInt)
deepWidths drawing = case Array.sort dividers of
  [ first, last ] → onLine first last
  _ → Nothing
  where
  segments = segmentsOf drawing
  onBaseline segment = isLevel segment && yOf segment.from == zero
  divider segment = isUpright segment
    && min (yOf segment.from) (yOf segment.to) <= zero
    && max (yOf segment.from) (yOf segment.to) >= zero
  dividers = map (xOf <<< _.from) (Array.filter divider segments)
  onLine first last = measured first last <$> Array.find onBaseline segments
  measured first last segment = [ first, last - first, xOf segment.to - last ]

closingForkLine ∷ Diagram
closingForkLine = ClauseDiagram
  { role: Primary
  , first: Forked fork
  , rest:
      [ { divider: SubjectPredicate Primary, slot: Plain (slotOf "run" []) } ]
  }
  where
  fork =
    { role: Primary
    , joinerRole: Connector
    , sides: Closing
    , first: conjunct "elephants"
    , rest: NonEmptyArray.cons' { joiner: "and", conjunct: conjunct "cats" }
        [ { joiner: "and", conjunct: conjunct "giraffes" } ]
    , correlative: Nothing
    , shared: []
    }
  conjunct word = { first: slotOf word [], rest: [] }

-- | The inner line's word advances 3840. G2e1 ruling 1 gives the
-- | extra width to its last stretch, centering the word to within
-- | half a unit. The two insets therefore differ by at most one unit.
heldShort ∷ Drawing → Maybe Boolean
heldShort drawing = do
  label ← Array.find ((_ == "cats") <<< _.text) (labelsOf drawing)
  let height = yOf label.start + BigInt.fromInt 400
  let start = xOf label.start
  line ← Array.find (under height start) (segmentsOf drawing)
  let
    difference = start - xOf line.from -
      (xOf line.to - start - BigInt.fromInt 3840)
  pure (max difference (negate difference) <= one)
  where
  under height start line = isLevel line && yOf line.from == height
    && xOf line.from <= start
    && start <= xOf line.to

-- | Elephants advances 8640, with 560 padding on each side. The
-- | other conjuncts have shorter advances and no further content.
closingSpans ∷ Drawing → Maybe Boolean
closingSpans drawing = do
  joiner ← Array.head (joinersOf drawing)
  let arms = closingArms drawing
  pure (Array.length arms == 2 && Array.all (flush joiner) arms)
  where
  flush joiner arm = xOf arm.from == xOf joiner.from
    && Array.any (endsAt arm) (levelSolid drawing)
  endsAt arm line = line.to == arm.from
    && xOf line.to - xOf line.from == BigInt.fromInt 9760

equalRuns ∷ Drawing → Maybe Boolean
equalRuns drawing = case closingArms drawing of
  [ first, last ] → compared first last
  _ → Nothing
  where
  run arm = xOf arm.to - xOf arm.from
  compared first last = Just (run first == run last)

-- | The fixed metric has no descenders. The inset is a hair of 100
-- | plus half the joiner's 75-unit stroke, rounded up to 38.
inkInset ∷ Drawing → Maybe BigInt
inkInset drawing = do
  joiner ← Array.head (joinersOf drawing)
  label ← Array.find ((_ == "and") <<< _.text) (labelsOf drawing)
  pure (xOf label.start - xOf joiner.from)

phraseWalls ∷ Drawing → Maybe Boolean
phraseWalls drawing = do
  joiner ← Array.head (joinersOf drawing)
  lever ← Array.find ((_ == "lever") <<< _.text) (labelsOf drawing)
  hinges ← Array.find ((_ == "hinges") <<< _.text) (labelsOf drawing)
  let end = xOf joiner.from
  pure
    ( xOf lever.start + BigInt.fromInt 4800 + BigInt.fromInt 138 <= end
        && xOf hinges.start + BigInt.fromInt 5760 > end
    )

clauseWall ∷ Drawing → Maybe Boolean
clauseWall drawing = do
  joiner ← Array.head (joinersOf drawing)
  label ← Array.find ((_ == "knows") <<< _.text) (labelsOf drawing)
  pure
    ( xOf label.start + BigInt.fromInt 4800 + BigInt.fromInt 138 <= xOf
        joiner.from
    )
