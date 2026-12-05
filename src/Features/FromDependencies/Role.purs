-- | The part a word plays where the mapping reads it (P2-T06 ruling 3),
-- | and the part a word's relation gives it wherever it stands. Where the
-- | mapping stops reading, at a word refused there or one nested deeper
-- | than JSON v2 reads, it records the word with its part, so the rules
-- | can still be applied below it (P2-T06 review F9). A word whose
-- | relation gives it no part, one the mapping reads nowhere (`xcomp`) or
-- | a conjunct read where no coordination stands, is still looked below:
-- | each of its dependents is read in the part its own relation gives it
-- | (P2-T06 review 3 F13). A part a relation gives is read as the mapping
-- | reads that relation, a coordination's reader included: a verb's
-- | adverbs and a noun's attributive nouns may be coordinated, an
-- | adverb's adverbs may not (P2-T06b review 1 F4).
module Features.FromDependencies.Role
  ( Role(..)
  , AdverbOf(..)
  , Host(..)
  , Pending
  , roleOf
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (maybe)
import Data.Tuple (Tuple(..), snd)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Relations
  ( adjectives
  , apposition
  , attributive
  , auxiliaries
  , caseMarker
  , coordinator
  , determiner
  , nameParts
  , nominalModifier
  , object
  , obliques
  , possessives
  , preconjunct
  , subjects
  , titleParts
  , verbAdverbs
  )

-- | A subject's or an object's noun phrase; a prepositional phrase's
-- | object; an adverb, of what it modifies; an appositive, of its host; a
-- | noun's modifier or a possessive's, read by its relation; a word that
-- | takes no children of its own; a word with no part, below which each
-- | dependent is read in its own; and a word refused where it stands, a
-- | dependent a predicate cannot take, below which each dependent is read
-- | in its own (P2-T06b session ruling R2).
data Role
  = NominalRole
  | PhraseRole
  | AdverbRole AdverbOf
  | AppositiveRole Host
  | NounModifierRole
  | PossessiveModifierRole
  | LeafRole
  | BelowRole
  | UnreadRole

derive instance Eq Role
derive instance Ord Role

-- | What an adverb modifies: a verb, whose adverbs may be coordinated, or
-- | an adverb, an adjective or a phrase, whose may not.
data AdverbOf = OfVerb | OfModifier

derive instance Eq AdverbOf
derive instance Ord AdverbOf

-- | Whether the noun phrase an appositive names again stands alone or is
-- | a conjunct of a coordination, on which no compound appositive stands
-- | (P2-T05b ruling 5). A word left to read keeps it, so the rule holds
-- | below the deepest level too (P2-T06b review 2 F1).
data Host = SingleHost | ConjunctHost

derive instance Eq Host
derive instance Ord Host

-- | A word the mapping did not read, with the part to read it in.
type Pending = { role ∷ Role, node ∷ Node }

-- | Each part, with the relations that give it. An adjective, a
-- | possessive and an attributive noun are read as a noun's modifiers,
-- | which their relations make them, and so is a name's title word whose
-- | relation is `compound`.
partsByRelation ∷ Array (Tuple (Array String) Role)
partsByRelation =
  [ Tuple (subjects <> [ object ]) NominalRole
  , Tuple (obliques <> [ nominalModifier ]) PhraseRole
  , Tuple verbAdverbs (AdverbRole OfVerb)
  , Tuple (adjectives <> possessives <> [ attributive ]) NounModifierRole
  , Tuple [ apposition ] (AppositiveRole SingleHost)
  , Tuple leaves LeafRole
  ]
  where
  leaves = [ determiner, caseMarker, coordinator, preconjunct ]
    <> auxiliaries
    <> nameParts
    <> Array.delete attributive titleParts

-- | The part the word's relation gives it wherever it stands; a word
-- | below which only its dependents' own parts apply for any other.
roleOf ∷ Node → Role
roleOf node = maybe BelowRole snd (Array.find holds partsByRelation)
  where
  holds (Tuple relations _) = Array.elem node.relation relations
