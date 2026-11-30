-- | The valid-analysis constructor is hidden, so only `validate` can vouch
-- | for an analysis.
-- expect: Unknown data constructor Validate.ValidAnalysis
module Negative.ValidAnalysisConstructor where

import Domain.Grammar as Grammar
import Features.Validate as Validate

forged ∷ Grammar.Analysis → Validate.ValidAnalysis
forged analysis = Validate.ValidAnalysis analysis
