-- | A relative clause measured as the sentence's clause is, then made its
-- | own level by its port's kind (`Features.Layout.ClauseLevel`), its
-- | line's parts measured as the caller (`Features.Layout.Branch`)
-- | measures a line's parts where they stand. Its line's phrases may
-- | pass under the next (G4d) even where the clause stands in a phrase's
-- | object, unless no line's may (`Features.Layout.Within`).
module Features.Layout.RelativeAt (relativeClauseWith) where

import Data.Either (Either)
import Domain.Diagram (Baseline)
import Domain.Fragment (Fragment)
import Features.Layout.CenteredPort (hasCenteredPort)
import Features.Layout.ClauseLevel (dependentClause)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Line (MeasurePart, lineOf)
import Features.Layout.PortFloor (clausePort)
import Features.Layout.Within (Within, inClause, topOf)

-- | The relative clause hanging where the branch measured with the
-- | `Within` given stands, its line measured by the function given, for
-- | each floor its port's run asks for.
relativeClauseWith
  ∷ (Within → MeasurePart) → Within → Baseline → Either LayoutFailure Fragment
relativeClauseWith measuresIn outer baseline =
  dependentClause style baseline.role (clausePort baseline)
    (hasCenteredPort baseline)
    beneath
  where
  style = outer.style
  beneath floor = lineOf style baseline.role (measuresIn (within floor))
    baseline.first
    baseline.rest
  within request = (topOf style)
    { portRequest = request
    , lineRole = baseline.role
    , passing = inClause outer.passing
    }
