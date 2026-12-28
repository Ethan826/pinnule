-- | How a coordination hangs each phrase among its conjuncts
-- | (`Features.Layout.Coordination`; owner ruling R1 of the P2-T04b
-- | continuation): as high as it stands clear, every step of its junction
-- | tried in turn, or below everything placed to its right, nothing
-- | scanned.
module Features.Layout.CoordinationRule (DepthRule(..)) where

-- | The rule for a phrase's depth among a coordination's conjuncts.
data DepthRule = LeastClear | BelowAll
