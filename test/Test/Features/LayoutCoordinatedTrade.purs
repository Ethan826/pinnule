-- | G4e: a joined phrase before the last is hung where its score, the
-- | fall of its actual junction plus the gap after it, is least
-- | (`Features.Layout.CoordinationTrade`), checked on scripted phrases
-- | (`Test.TradeScans`) whose own step is 2 and whose bound hangs them at
-- | 10, every gap 9 falls but the bound's, which is nothing: the depth
-- | scan settles on step 10, at 10 falls. Each fixed case states the
-- | step it expects, and the exhaustive scorer agrees with it; the slow
-- | tier runs the scorer on generated scripts, and on generated joined
-- | groups laid out (`Test.Features.LayoutCoordinatedTradeGenerated`).
module Test.Features.LayoutCoordinatedTrade
  ( layoutCoordinatedTradeSpec
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import Domain.Geometry (Units, fromInt)
import Effect.Class (liftEffect)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.TradeScans
  ( Script
  , countedTrade
  , exhaustiveStep
  , falls
  , scriptWith
  , tradedStep
  )

layoutCoordinatedTradeSpec ∷ Spec Unit
layoutCoordinatedTradeSpec =
  describe "Features.Layout, joined phrases traded up" do
    -- Its own step scores 2 falls and a fall, the settled 10 falls.
    it "takes the phrase's own step, reused, at one end" $ deferred \_ →
      chosen (gaps [ Tuple 2 (falls 1) ]) `shouldEqual` both 2
    -- Step 9 scores 9 falls and a unit.
    it "takes the last step before the end, at the other" $ deferred \_ →
      chosen (gaps [ Tuple 9 (fromInt 1) ]) `shouldEqual` both 9
    -- Step 9 scores 10 falls, as the settled hanging does.
    it "keeps the settled hanging against an equal" $ deferred \_ →
      chosen (gaps [ Tuple 9 (falls 1) ]) `shouldEqual` both 10
    -- Steps 7 and 8 both score 8 falls and a unit; the gap counted twice
    -- would take 8.
    it "takes the first of two equal requests" $ deferred \_ →
      chosen (gaps [ Tuple 7 (falls 1 <> fromInt 1), Tuple 8 (fromInt 1) ])
        `shouldEqual` both 7
    -- Asked for step 4, it lands at 11, past the end, where it scores 16
    -- falls; scored at step 4 it would score 9 and be taken.
    it "scores a request where it lands, past the end" $ deferred \_ →
      chosen
        ( scriptWith
            { gaps: [ Tuple 11 (falls 5) ]
            , landings: [ Tuple 4 11 ]
            , known: []
            }
        )
        `shouldEqual` both 10
    -- Hung: its own step and the bound; steps 3, 4 and 7 to 9 in the
    -- depth scan, whose bound passes 5 and 6; and in the trade 3, 4, 6
    -- and 7 to 9. Step 5's bound, 5 falls and 5 falls, equals the best,
    -- 10 falls, and is passed; step 6's, a unit less, is hung.
    it "passes a request whose bound equals the best, and hangs a better"
      $ deferred \_ → do
          counted ← liftEffect (countedTrade pruned)
          counted `shouldEqual` { outcome: "10", calls: 13 }
    -- Asked for step 4, it lands at 8, where its gap is nothing, and the
    -- depth scan settles there, at 8 falls. Hung: its own step and the
    -- bound; steps 3 to 9 in the depth scan; and in the trade 3 and 5 to
    -- 7, its end 8. Step 4 gave the settled hanging, which is reused: hung
    -- again, the count would be 14.
    it "reuses the settled hanging for the request that gave it"
      $ deferred \_ → do
          counted ← liftEffect (countedTrade landedDeeper)
          counted `shouldEqual` { outcome: "8", calls: 13 }
  where
  gaps listed = scriptWith { gaps: listed, landings: [], known: [] }
  both step = { traded: Just (fromInt step), exhaustive: Just (fromInt step) }
  pruned = scriptWith
    { gaps: []
    , landings: []
    , known: [ Tuple 5 (falls 5), Tuple 6 (falls 4 <> fromInt (-1)) ]
    }
  landedDeeper = scriptWith
    { gaps: [ Tuple 8 mempty ], landings: [ Tuple 4 8 ], known: [] }

-- | The step the trade takes and the one the exhaustive scorer takes.
chosen ∷ Script → { traded ∷ Maybe Units, exhaustive ∷ Maybe Units }
chosen script =
  { traded: tradedStep script, exhaustive: exhaustiveStep script }
