-- | The notation rules take only a validated analysis, so an analysis that
-- | was never checked cannot be drawn.
-- expect: TypesDoNotUnify
module Negative.DiagramsUnvalidated where

import Data.Array.NonEmpty as NonEmptyArray
import Domain.Diagram as Diagram
import Domain.Grammar as Grammar
import Features.Notation as Notation

unchecked
  ∷ Grammar.Analysis → NonEmptyArray.NonEmptyArray Diagram.Diagram
unchecked analysis = Notation.diagrams analysis
