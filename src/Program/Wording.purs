-- | How the command line names an alternative, and words a misplaced
-- | relative word or clause found by validation in an analysis built in
-- | code (P3-T02b rulings 1 and 3), in the decoder's own wording
-- | (`Domain.Grammar.RelativeWording`). `Program.Messages` re-exports
-- | what it shares.
module Program.Wording
  ( alternativeAt
  , misplacedLine
  , tooManyPhraseAdverbsLine
  , connectorLine
  , armLine
  ) where

import Prelude

import JS.BigInt (BigInt)
import JS.BigInt as BigInt

import Domain.Geometry (Point(..))
import Domain.Grammar.RelativeWording (misplacedWording)
import Domain.Grammar.RelativeWords (Found)
import Features.Layout.ConnectorFailure (ConnectorFailure(..))
import Format.Svg.Number (formatUnits)

alternativeAt ∷ Int → String
alternativeAt alternative = "alternatives[" <> show alternative <> "]"

-- | Why a relative clause's connector cannot be hung, and the anchor it
-- | would leave from, in units (P3-T02b ruling 4).
connectorLine ∷ Int → ConnectorFailure → String
connectorLine alternative failure = alternativeAt alternative <> ": "
  <> reasonOf failure
  where
  reasonOf found = case found of
    TwoClausesOnOneAnchor anchor → reasonAt "two clauses hang at " anchor
    NotOnePort anchor → reasonAt "a clause has not one port, at " anchor
    NoDropClears anchor → reasonAt "no drop clears the clause at " anchor
    ConnectorCrossesRay anchor →
      reasonAt "a connector would cross a ray, at " anchor
    ConnectorCrossesBody anchor →
      reasonAt "a connector would cross a stroke, at " anchor
  reasonAt reason anchor = reason <> at anchor
  at (Point point) = "(" <> formatUnits point.x <> ", "
    <> formatUnits point.y
    <> ")"

-- | The relative word or clause's path, then why it is refused.
misplacedLine
  ∷ { alternative ∷ Int, path ∷ String, found ∷ Found } → String
misplacedLine misplaced = alternativeAt misplaced.alternative <> "."
  <> misplaced.path
  <> ": "
  <> misplacedWording misplaced.found

-- | The phrase at which the print's single-adverb limit is exceeded.
tooManyPhraseAdverbsLine ∷ { alternative ∷ Int, path ∷ String } → String
tooManyPhraseAdverbsLine place = alternativeAt place.alternative <> "."
  <> place.path
  <> ": the print draws one adverb of a whole phrase and no more"

-- | The unsupported run of a fork arm, in whole units.
armLine ∷ Int → { x ∷ BigInt, y ∷ BigInt } → String
armLine alternative run = alternativeAt alternative
  <> ": unsupported fork arm run ("
  <> BigInt.toString run.x
  <> ", "
  <> BigInt.toString run.y
  <> ")"
