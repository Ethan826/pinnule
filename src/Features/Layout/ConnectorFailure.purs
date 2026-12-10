-- | Why pending clauses cannot be placed (P3-T02a ruling 5), each naming
-- | the anchor it is about: two clauses on one anchor, or in one column
-- | (R2-9, refused until G1 is designed); a clause without exactly one
-- | port; a clause no drop on the lattice clears; or a connector, hung at
-- | the drop that clears its clause, crossing a ray the level keeps
-- | (review 2, N2) or a stroke or label of the level or the clause other
-- | than the lines its ends sit on (review 3, F1).
module Features.Layout.ConnectorFailure
  ( ConnectorFailure(..)
  , ConnectorErrors
  , connectorFailure
  ) where

import Prelude

import Data.Variant (Variant, inj)
import Domain.Geometry (Point)
import Type.Proxy (Proxy(..))

data ConnectorFailure
  = TwoClausesOnOneAnchor Point
  | NotOnePort Point
  | NoDropClears Point
  | ConnectorCrossesRay Point
  | ConnectorCrossesBody Point

derive instance Eq ConnectorFailure

instance Show ConnectorFailure where
  show failure = case failure of
    TwoClausesOnOneAnchor anchor → named "TwoClausesOnOneAnchor" anchor
    NotOnePort anchor → named "NotOnePort" anchor
    NoDropClears anchor → named "NoDropClears" anchor
    ConnectorCrossesRay anchor → named "ConnectorCrossesRay" anchor
    ConnectorCrossesBody anchor → named "ConnectorCrossesBody" anchor
    where
    named name anchor = "(" <> name <> " " <> show anchor <> ")"

type ConnectorErrors r = (connector ∷ ConnectorFailure | r)

connectorFailure ∷ ∀ r. ConnectorFailure → Variant (ConnectorErrors r)
connectorFailure = inj (Proxy ∷ Proxy "connector")
