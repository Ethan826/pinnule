-- | A finding is one rule broken at one place.
module Style.Finding
  ( Finding
  , findingAt
  , tokenFinding
  ) where

import Prelude

import PureScript.CST.Types (SourceRange, SourceToken)

-- | A rule id, the line it was broken on (counted from 1) and why.
type Finding = { rule ∷ String, line ∷ Int, message ∷ String }

-- | A finding at the start of a parser range, whose lines count from 0.
findingAt ∷ String → String → SourceRange → Finding
findingAt rule message range =
  { rule, line: range.start.line + 1, message }

-- | A finding at a token.
tokenFinding ∷ String → String → SourceToken → Finding
tokenFinding rule message token = findingAt rule message token.range
