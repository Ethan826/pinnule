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
import Test.DrawingShapes (labelOf)
import Test.ForkReading (xOf, yOf)
import Test.LayoutDiagrams
  ( clause
  , slotOf
  , isLevel
  , isUpright
  , segmentsOf
  , labelsOf
  )
import Test.LayoutFixtures (checkedStyle, drawnDiagram, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

centeredExtensionsSpec ∷ Spec Unit
centeredExtensionsSpec = describe "G2d long and extended stretches" do
  it "grows the verb stretch when a deep subject phrase reaches the object"
    $ deferred \_ → do
        map deepWidths (drawnDiagram fixtureSettings deepPhraseLine)
          `shouldEqual` pure (Just (map BigInt.fromInt [ 6049, 9121, 4000 ]))
  it "keeps the solved short conjunct's word when carried to its joiner"
    $ deferred \_ → do
        map heldShort (drawnDiagram fixtureSettings closingForkLine)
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

-- | The inner line originally needs 3840 + 1120. Its right end goes
-- | further to the closing joiner. The original 560 leading inset
-- | therefore remains smaller than the trailing inset (G2d R8).
heldShort ∷ Drawing → Maybe Boolean
heldShort drawing = do
  label ← Array.find ((_ == "cats") <<< _.text) (labelsOf drawing)
  let height = yOf label.start + BigInt.fromInt 400
  let start = xOf label.start
  line ← Array.find (under height start) (segmentsOf drawing)
  pure
    ( start - xOf line.from == BigInt.fromInt 560
        && xOf line.to - start - BigInt.fromInt 3840 > BigInt.fromInt 560
    )
  where
  under height start line = isLevel line && yOf line.from == height
    && xOf line.from <= start
    && start <= xOf line.to
