-- | The close line's check through the line's own solve (G4c procedure
-- | step 5, R2): a frame row stands the subject divider where the test
-- | chooses, and the line drawn is compared with the ordinary line and
-- | with the candidate the solve weighed (`Test.CloseSolveFixtures`).
-- | The crowded subject "a" with "m", "n" and "o", before "v" with "p",
-- | in the fixed metric at 1600 and the reference settings. Distances run
-- | from the last slant's top to the divider's center.
module Test.Features.LayoutCloseSolved (layoutCloseSolvedSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Domain.Diagram (Role(..))
import Domain.Geometry (Units, fromInt, negateUnits)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Line (MeasurePart)
import Features.Layout.Style (Style)
import Test.CloseSolveFixtures
  ( Rows
  , attachmentOf
  , candidateOf
  , dividerPast
  , linesOf
  , styleWithTall
  , widthAtLeast
  , withBox
  )
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | Which line is drawn, where the candidate stood the divider, its width
-- | against the ordinary line's, and whether the slot's shapes forbid it
-- | there.
type Weighed =
  { drawn ∷ String
  , distance ∷ Units
  , widths ∷ Ordering
  , forbidden ∷ Boolean
  }

layoutCloseSolvedSpec ∷ Spec Unit
layoutCloseSolvedSpec = describe "Features.Layout, the close line solved" do
  forbiddenSpec
  farthestSpec
  equalSpec

-- | No drawn subject has a forbidden interval inside its window: the
-- | crowded subject's nearest past its last attachment runs from 1574,
-- | where the lowered word's ink begins. So the lowered measuring adds a
-- | box 1260 to 1270 past the last attachment, 300 to 400 below the
-- | line, across the divider's stroke, which runs to 803 below it. A
-- | divider of half stroke 75 comes nearer it than a hair, 100, at every
-- | distance from 1086 to 1444: so at 1200, within 1.2 T = 1344, and not
-- | at the window's least, 1064, which the solve would take unforced.
forbiddenSpec ∷ Spec Unit
forbiddenSpec = describe "with the divider in a forbidden interval" do
  it "draws the ordinary line, the candidate shorter and within 1.2 T"
    $ deferred \_ →
        weighedAt 1120 boxed 1200 `shouldEqual` pure
          { drawn: ordinary
          , distance: fromInt 1200
          , widths: LT
          , forbidden: true
          }
  it "draws the candidate at the same distance without the box"
    $ deferred \_ →
        weighedAt 1120 plain 1200 `shouldEqual` pure
          { drawn: candidate
          , distance: fromInt 1200
          , widths: LT
          , forbidden: false
          }
  where
  boxed style = withBox style { from: 1260, to: 1270 }

-- | With T = 1121, 1.2 T = 1345.2: the divider may stand 1345 from the
-- | slant, rounded down, and not 1346, rounded up.
farthestSpec ∷ Spec Unit
farthestSpec = describe "at a tall letter of 1121" do
  it "draws the candidate with the divider at 1345" $ deferred \_ →
    weighedAt 1121 plain 1345 `shouldEqual` pure
      { drawn: candidate, distance: fromInt 1345, widths: LT, forbidden: false }
  it "draws the ordinary line with the divider at 1346, though shorter"
    $ deferred \_ →
        weighedAt 1121 plain 1346 `shouldEqual` pure
          { drawn: ordinary
          , distance: fromInt 1346
          , widths: LT
          , forbidden: false
          }

-- | A frame row making the whole line 500 wider than the ordinary line
-- | needs, so that both lines take that width.
equalSpec ∷ Spec Unit
equalSpec = describe "with a frame as wide for either line" do
  it "draws the ordinary line, the candidate as wide and clear"
    $ deferred \_ →
        weighedWide unit `shouldEqual` pure
          { drawn: ordinary
          , distance: fromInt 1064
          , widths: EQ
          , forbidden: false
          }

-- | The line drawn at the tall letter given, measured as given, its
-- | divider stood at least the distance given from the last slant.
weighedAt ∷ Int → (Style → MeasurePart) → Int → Either String Weighed
weighedAt tall measuring distance = do
  style ← styleWithTall tall
  attachment ← attachmentOf style (measuring style)
  weighed style (measuring style) attachment
    (dividerPast (attachment <> fromInt distance))

-- | The line drawn inside a frame 500 wider than its ordinary width.
weighedWide ∷ Unit → Either String Weighed
weighedWide _ = do
  style ← styleWithTall 1120
  attachment ← attachmentOf style (plain style)
  free ← linesOf style (plain style) (const [])
  weighed style (plain style) attachment
    (widthAtLeast (free.ordinary.width <> fromInt 500))

-- | The line's own measuring.
plain ∷ Style → MeasurePart
plain style = lineMeasure style Primary

weighed ∷ Style → MeasurePart → Units → Rows → Either String Weighed
weighed style measure attachment rows = do
  lines ← linesOf style measure rows
  weighing ← candidateOf style measure rows
  pure
    { drawn: drawnOf lines weighing.width
    , distance: weighing.position <> negateUnits attachment
    , widths: compare weighing.width lines.ordinary.width
    , forbidden: Array.any (holds weighing.position) weighing.window.forbidden
    }
  where
  drawnOf lines width
    | lines.drawn == lines.ordinary = ordinary
    | lines.drawn.width == width = candidate
    | otherwise = neither
  holds position interval = interval.after < position
    && position < interval.before

-- | The lines a test may find drawn.
ordinary ∷ String
ordinary = "the ordinary line"

candidate ∷ String
candidate = "the close candidate"

neither ∷ String
neither = "neither"
