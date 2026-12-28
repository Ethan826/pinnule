-- | A relative clause measured as the sentence's clause is, then made its
-- | own level by its port's kind (`Features.Layout.ClauseLevel`), its
-- | line's parts measured as the caller (`Features.Layout.Branch`)
-- | measures a line's parts where they stand.
module Features.Layout.RelativeAt (relativeClauseWith) where

import Data.Either (Either)
import Domain.Diagram (Baseline)
import Domain.Fragment (Fragment)
import Features.Layout.CenteredPort (hasCenteredPort)
import Features.Layout.ClauseLevel (dependentClause)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Line (MeasurePart, lineOf)
import Features.Layout.PortFloor (clausePort)
import Features.Layout.Style (Style)
import Features.Layout.Within (Within, topOf)

-- | The relative clause, its line measured by the function given, for
-- | each floor its port's run asks for.
relativeClauseWith
  ∷ (Within → MeasurePart) → Style → Baseline → Either LayoutFailure Fragment
relativeClauseWith measuresIn style baseline =
  dependentClause style baseline.role (clausePort baseline)
    (hasCenteredPort baseline)
    beneath
  where
  beneath floor = lineOf style baseline.role (measuresIn (within floor))
    baseline.first
    baseline.rest
  within request = (topOf style)
    { portRequest = request, lineRole = baseline.role }
