-- | The connector layout's specs in the fast tier (P3-T02a): the
-- | translation laws of what fragments carry for connectors, rays and
-- | the shelf beside Kennedy's fit, placing pending clauses, the port
-- | rule, the placements that are not band fits, and the generated
-- | property, the sampled ones at their small sizes; the fast paths of
-- | the fit and the stacking (P3-T02b), and the relative clauses drawn
-- | on that layout (`Test.RelativeSpecs`).
module Test.ConnectorSpecs (connectorSpecs) where

import Prelude

import Test.PossessiveAdverbSpecs (possessiveAdverbSpecs)
import Test.RelativeSpecs (relativeSpecs)
import Test.Domain.Reserve (reserveSpec)
import Test.Domain.ReserveFastPath (reserveFastPathSpec)
import Test.Domain.ShearProperties (shearProperties)
import Test.Features.LayoutConnectorIdentity (layoutConnectorIdentitySpec)
import Test.Features.LayoutConnectorPort (layoutConnectorPortSpec)
import Test.Features.LayoutConnectorStrokes (layoutConnectorStrokesSpec)
import Test.Features.LayoutConnectors (layoutConnectorsSpec)
import Test.Features.LayoutConnectorsGenerated (layoutConnectorsGenerated)
import Test.Features.LayoutReservedForks (layoutReservedForksSpec)
import Test.Features.LayoutReservedPhrases (layoutReservedPhrasesSpec)
import Test.Features.LayoutReservedSupports (layoutReservedSupportsSpec)
import Test.Features.LayoutRelativesGenerated (layoutRelativesGenerated)
import Test.Features.LayoutReservedPlacements
  ( layoutReservedPlacementsSpec
  )
import Test.Spec (Spec)
import Test.Tier.FastSampled (smallGroup)

connectorSpecs ∷ Spec Unit
connectorSpecs = do
  smallGroup shearProperties
  reserveSpec
  reserveFastPathSpec
  layoutConnectorsSpec
  layoutConnectorStrokesSpec
  layoutConnectorIdentitySpec
  layoutConnectorPortSpec
  smallGroup layoutConnectorsGenerated
  layoutReservedPlacementsSpec
  layoutReservedPhrasesSpec
  layoutReservedForksSpec
  layoutReservedSupportsSpec
  relativeSpecs
  possessiveAdverbSpecs
  smallGroup layoutRelativesGenerated
