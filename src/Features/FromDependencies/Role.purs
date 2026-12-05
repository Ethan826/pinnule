-- | The part a word plays where the mapping reads it (P2-T06 ruling 3),
-- | and the part a word's relation gives it wherever it stands. Where the
-- | mapping stops reading, at a word refused there or one nested deeper
-- | than JSON v2 reads, it records the word with its part, so the rules
-- | can still be applied below it (P2-T06 review F9).
module Features.FromDependencies.Role
  ( Role(..)
  , Pending
  , roleOf
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe)
import Data.Tuple (Tuple(..), snd)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Relations
  ( adjectives
  , apposition
  , attributive
  , auxiliaries
  , caseMarker
  , determiner
  , nameParts
  , nominalModifier
  , object
  , obliques
  , possessives
  , subjects
  , titleParts
  , verbAdverbs
  )

-- | A subject's or an object's noun phrase; a prepositional phrase's
-- | object; an adverb; an appositive; a noun's modifier or a possessive's,
-- | read by its relation; and a word that takes no children of its own.
data Role
  = NominalRole
  | PhraseRole
  | AdverbRole
  | AppositiveRole
  | NounModifierRole
  | PossessiveModifierRole
  | LeafRole

derive instance Eq Role
derive instance Ord Role

-- | A word the mapping did not read, with the part to read it in.
type Pending = { role ∷ Role, node ∷ Node }

-- | Each part, with the relations that give it. An adjective and a
-- | possessive are read as a noun's modifiers, which their relations
-- | make them.
partsByRelation ∷ Array (Tuple (Array String) Role)
partsByRelation =
  [ Tuple (subjects <> [ object ]) NominalRole
  , Tuple (obliques <> [ nominalModifier ]) PhraseRole
  , Tuple verbAdverbs AdverbRole
  , Tuple (adjectives <> possessives) NounModifierRole
  , Tuple [ apposition ] AppositiveRole
  , Tuple leaves LeafRole
  ]
  where
  leaves = [ determiner, attributive, caseMarker ]
    <> auxiliaries
    <> nameParts
    <> titleParts

-- | The part the word's relation gives it wherever it stands; nothing for
-- | a relation the mapping reads nowhere, below which no rule applies.
roleOf ∷ Node → Maybe Role
roleOf node = map snd (Array.find holds partsByRelation)
  where
  holds (Tuple relations _) = Array.elem node.relation relations
