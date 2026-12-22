-- | Relative clauses as drawn in EB Garamond (P3-T02b ruling 4 and the
-- | task's table), each fact read from the drawing's primitives alone
-- | (`Test.RelativeDrawn`, `Test.RelativeRuns`), on every row and every
-- | clause of it (`Test.RelativeRows`): each clause's own line in the
-- | modifier-line stroke, pieces and all, and each connector dashed in
-- | the connector stroke from a line to the line holding the relative,
-- | in that stroke too; each port where its row's place puts it on the
-- | line its relative stands on (`Test.RelativePorts`), its upward ray
-- | clear of the clause and a unit further left not; the least drop
-- | (`Test.RelativeDrops`); the subject divider clear of DS04's anchor's
-- | ray by the least amount (owner ruling R3); DS05's clause hung at its
-- | fork conjunct; DS07's inner clause drawn at the outer clause's level;
-- | and the shelf in sheared u between clauses side by side (DS06, and
-- | two clauses on one line, the left one wide).
module Test.RelativeGeometry (relativeGeometrySpec) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram (Role(..))
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, strokeFor)
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.RelativeConnectors (connectorFaultsOf, connectorsOf)
import Test.RelativeDrawn (anchorLine, movedLeft, portLine, rayClears)
import Test.RelativeDrops (droppedLeast)
import Test.RelativeInitial (initialFaults)
import Test.RelativeLevels
  ( dividerClearance
  , hungAtConjunct
  , innerDrawnFirst
  , shelfClearance
  )
import Test.RelativePorts (portFactsOf)
import Test.RelativeRows (DrawnRow, rows, sideBySide)
import Test.RelativeRuns (Relatives, runsOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | A fact checked on a row's drawing, given its clauses.
type Rule = TextMetrics → Style → Relatives → Drawing → Array String

relativeGeometrySpec ∷ Spec Unit
relativeGeometrySpec = describe "Features.Layout, relative clauses drawn" do
  it "draws each clause's line and connector in its stroke, end to end"
    $ deferred \_ → faultsIn everyRow strokeFaults
  it "ends each port where its row puts it, on its relative's line"
    $ deferred \_ → faultsIn everyRow portFactsIn
  it "ends each port where its ray clears the clause; a unit left, not"
    $ deferred \_ → faultsIn everyRow portFaults
  it "clears each clause and drops clauses outside closing forks the least"
    $ deferred \_ → faultsIn everyRow droppedLeast
  it "places every closing conjunct's clause least at its own widths"
    $ deferred \_ → withGaramond (garamondSettings unit) \metrics style →
        Array.concatMap (initialRowFaults metrics style) rows `shouldEqual` []
  it "stands DS04's divider clear of the anchor's ray by the least amount"
    $ deferred \_ → faultsIn [ "DS04" ] (alone dividerClearance)
  it "hangs DS05's clause at its conjunct, the lower conjunct below it"
    $ deferred \_ → faultsIn [ "DS05" ] (alone hungAtConjunct)
  it "draws DS07's inner clause at the outer clause's level, each once"
    $ deferred \_ → faultsIn [ "DS07" ] (alone innerDrawnFirst)
  it "keeps DS06's second anchor clear of the first clause in sheared u"
    $ deferred \_ → faultsIn [ "DS06" ] shelfClearance
  it "draws two clauses side by side, the left one wide, uncrossed"
    $ deferred \_ → faultsIn [ sideBySide ] (alone uncrossed)
  it "keeps the right one's anchor clear of the left one in sheared u"
    $ deferred \_ → faultsIn [ sideBySide ] shelfClearance

everyRow ∷ Array String
everyRow = map _.id rows

initialRowFaults ∷ TextMetrics → Style → DrawnRow → Array String
initialRowFaults metrics style row = map ((row.id <> ": ") <> _)
  (initialFaults metrics style row)

-- | The rule, which needs no clauses named.
alone ∷ (TextMetrics → Style → Drawing → Array String) → Rule
alone rule metrics style _ = rule metrics style

-- | No connector crossing anything, nothing out of bounds or too near,
-- | and two connectors.
uncrossed ∷ TextMetrics → Style → Drawing → Array String
uncrossed metrics _ drawing = connectorFaultsOf metrics drawing
  <> boundsFaults metrics drawing
  <> clearanceFaults metrics (garamondSettings unit).textGap drawing
  <> fault (Array.length (connectorsOf drawing) /= 2) "not two connectors"

-- | Every fault the rule finds in the rows' drawings, each named by its
-- | row, is none.
faultsIn ∷ Array String → Rule → Aff Unit
faultsIn ids rule = withGaramond (garamondSettings unit) \metrics style →
  Array.concatMap (faultsOf metrics style) (Array.filter chosen rows)
    `shouldEqual` []
  where
  chosen row = Array.elem row.id ids
  faultsOf metrics style row = either (named row <<< pure)
    (Array.concatMap (named row <<< rule metrics style row.relatives))
    (drawnAll style row.analysis)
  named row = map ((row.id <> ": ") <> _)

-- | Each clause's own line, every piece of it, solid in the
-- | modifier-line stroke; each connector dashed in the connector stroke,
-- | from a level line to one in the modifier-line stroke. Where on its
-- | line the port stands is `portFactsIn`'s to check.
strokeFaults ∷ Rule
strokeFaults _ style relatives drawing =
  Array.concatMap connectorFaults (connectorsOf drawing)
    <> either pure (Array.concatMap lineFaults)
      (runsOf drawing relatives.clauses)
  where
  secondary = strokeFor style Secondary
  lineFaults run =
    fault (Array.null run.line) (run.clause.verb <> ": no line drawn")
      <> fault (Array.any ((_ /= secondary) <<< _.stroke) run.line)
        (run.clause.verb <> ": its line in another stroke")
  connectorFaults connector =
    fault (connector.stroke /= strokeFor style Connector)
      ("a connector in another stroke at " <> show connector.from)
      <> fault (anchorLine drawing connector == Nothing)
        ("an anchor on no line at " <> show connector.from)
      <> maybe [ "a port on no line at " <> show connector.to ]
        (portStroke connector)
        (portLine drawing connector)
  portStroke connector line =
    fault (line.stroke /= secondary)
      ("a port's line in another stroke at " <> show connector.to)

-- | Each port where its row puts it.
portFactsIn ∷ Rule
portFactsIn metrics _ relatives drawing =
  portFactsOf metrics relatives drawing

-- | Each port's ray clear of everything between the port and its anchor's
-- | line, by its reach and an em / 16; the port a unit further left, not.
portFaults ∷ Rule
portFaults metrics style _ drawing = Array.concatMap faultsOf
  (connectorsOf drawing)
  where
  clearing =
    { width: connectorWidth style, margin: sixteenthOfEm (settingsOf style) }
  clearsAt ends = rayClears metrics clearing drawing ends
  faultsOf connector =
    fault (not (clearsAt { anchor: connector.from, port: connector.to }))
      ("a port's ray crosses the clause at " <> show connector.to)
      <> fault
        ( clearsAt
            { anchor: connector.from, port: movedLeft 1 connector.to }
        )
        ("a port a unit shorter still clears at " <> show connector.to)

-- | The message, if the fault is there.
fault ∷ Boolean → String → Array String
fault found message
  | found = [ message ]
  | otherwise = []
