-- | The diagrams the G2b print-mark specs read (`Test.Features.LayoutMarks`):
-- | "stone rests" with modifiers of the subject, a phrase "on sand", and
-- | that phrase joined to "still" first or last (G4b).
module Test.MarksDiagrams
  ( sentence
  , modifier
  , phrase
  , joined
  , joinedLast
  ) where

import Data.Array.NonEmpty as NonEmptyArray
import Domain.Diagram (Branch(..), Diagram(..), Divider(..), Part(..), Role(..))
import Test.LayoutDiagrams (slotOf)

sentence ∷ Role → Array Branch → Diagram
sentence role branches = ClauseDiagram
  { role
  , first: Plain ((slotOf "stone" []) { branches = branches })
  , rest:
      [ { divider: SubjectPredicate role, slot: Plain (slotOf "rests" []) } ]
  }

modifier ∷ String → Array Branch → Branch
modifier word dependents = Slant { role: Secondary, word, dependents }

phrase ∷ Branch
phrase = Phrase
  { role: Secondary
  , preposition: "on"
  , object: Plain (slotOf "sand" [])
  , dependents: []
  , phraseDependents: []
  }

-- | "on sand" joined to "still", the phrase first, so that it hangs below
-- | the dashed line (G4b step 5). The long joiner, "nevertheless", widens
-- | the gap so far that "sand" stands clear of "still" with the phrase
-- | where it first hangs: the conjuncts' fit lowers it nowhere
-- | (`Features.Layout.CoordinationDepth`), and its junction is read.
joined ∷ Diagram
joined = sentence Primary
  [ Coordination
      { role: Secondary
      , joinerRole: Connector
      , first: phrase
      , rest: NonEmptyArray.singleton
          { joiner: "nevertheless", branch: modifier "still" [] }
      }
  ]

-- | "still" joined to "on sand", the phrase last, so that it hangs from
-- | the line as it would unjoined (G4b step 3).
joinedLast ∷ Diagram
joinedLast = sentence Primary
  [ Coordination
      { role: Secondary
      , joinerRole: Connector
      , first: modifier "still" []
      , rest: NonEmptyArray.singleton
          { joiner: "and", branch: phrase }
      }
  ]
