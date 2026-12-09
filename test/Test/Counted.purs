-- | How many words a layout measures, counted exactly: a counting
-- | function is threaded into the text metric's advance, so each word
-- | whose advance layout asks for is counted once. The fixed metric, the
-- | committed fonts' metrics and the layout are deterministic, so the
-- | count for a given drawing is the same on every run and on every
-- | machine, however loaded (P3-T01b ruling 1). The work the counted
-- | tests guard re-measures words, so the count rises with it.
module Test.Counted
  ( Counted
  , countedCalls
  , countingWith
  ) where

import Prelude

import Domain.TextMetrics (TextMetrics)
import Effect (Effect)

-- | The drawing's outcome, and how many words were measured for it.
type Counted = { outcome ∷ String, calls ∷ Int }

-- | Runs the drawing given with a counting function, which the drawing
-- | threads into its metric (`countingWith`), and gives its outcome with
-- | the count.
foreign import countedCalls ∷ ((String → String) → String) → Effect Counted

-- | The metric with the counting function given run on every word whose
-- | advance is asked for.
countingWith ∷ (String → String) → TextMetrics → TextMetrics
countingWith count metrics = metrics { advance = metrics.advance <<< count }
