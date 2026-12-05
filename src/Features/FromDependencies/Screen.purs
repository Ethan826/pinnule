-- | What the bridge refuses by name before it reads the tree (P2-T06
-- | ruling 3, P2-T06b ruling 1): an empty node, an understood element of
-- | Phase 3; a second root; ClearNLP's relations (`dobj`, `pobj`, `prep`,
-- | `poss`), which spaCy's English models write in place of UD v2's; a
-- | compound sentence, a conjunct verb with a subject of its own, read in
-- | Phase 3; and any relation the mapping does not read, named with its
-- | subtype, which is never stripped (`obl:tmod` is not `obl`).
module Features.FromDependencies.Screen (screenRefusals) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Dependencies
  ( Dependencies
  , EmptyNode
  , SyntacticWord
  , rootHead
  , wordHead
  )
import Features.FromDependencies.Refusal
  ( Culprit(..)
  , Refusal
  , RefusalKind(..)
  )
import Features.FromDependencies.Relations
  ( conjunct
  , readRelations
  , subjects
  , verb
  )

-- | ClearNLP's names for UD's `obj`, `case`, `nmod` and `nmod:poss`.
clearNlpRelations ∷ Array String
clearNlpRelations = [ "dobj", "pobj", "prep", "poss" ]

-- | What an empty FORM is written as.
noForm ∷ String
noForm = "_"

clearNlp ∷ String
clearNlp = ", ClearNLP's label, as spaCy writes it; "
  <> "UD v2 relations are needed, as Stanza and UDPipe write them"

unread ∷ String
unread = ", which Phase 2 does not read"

-- | Every refusal by name, in no particular order.
screenRefusals ∷ Dependencies → Array Refusal
screenRefusals sentence = map emptyNode sentence.emptyNodes
  <> map secondRoot (Array.drop 1 roots)
  <> Array.mapMaybe relationRefusal sentence.words
  <> compoundSentences sentence.words
  <> map repeatedId (Array.catMaybes (Array.zipWith repeated sorted later))
  where
  roots = Array.filter isRoot sentence.words
  isRoot word = word.head == rootHead
  sorted = Array.sortWith _.id sentence.words
  later = Array.drop 1 sorted
  repeated earlier word = if earlier.id == word.id then Just word else Nothing

-- | Each conjunct verb with a subject of its own, refused.
compoundSentences ∷ Array SyntacticWord → Array Refusal
compoundSentences words =
  map compoundSentence (Array.filter hasSubject conjunctVerbs)
  where
  conjunctVerbs = Array.filter isConjunctVerb words
  isConjunctVerb word = word.relation == conjunct && word.upos == verb
  hasSubject word = Array.any (isSubjectOf word) words
  isSubjectOf word other = other.head == wordHead word.id
    && Array.elem other.relation subjects

-- | A second word with an ID, which `Format.Conllu` never gives: the
-- | bridge places one word per ID.
repeatedId ∷ SyntacticWord → Refusal
repeatedId word =
  { kind: UnplacedWord
  , culprit: WordAt word.id
  , says: show word.form <> " repeats the ID of another word"
  }

emptyNode ∷ EmptyNode → Refusal
emptyNode node =
  { kind: EmptyNode
  , culprit: EmptyNodeAt node.position
  , says: formIs node.form <> "an understood element, read in Phase 3"
  }

-- | The form named as the subject of what follows, if it has one.
formIs ∷ String → String
formIs form = if form == noForm then "" else quotedIs
  where
  quotedIs = show form <> " is "

secondRoot ∷ SyntacticWord → Refusal
secondRoot word =
  { kind: SeveralRoots
  , culprit: WordAt word.id
  , says: show word.form <> " is a second root; one sentence has one"
  }

compoundSentence ∷ SyntacticWord → Refusal
compoundSentence word =
  { kind: CompoundSentence
  , culprit: WordAt word.id
  , says: show word.form <> " is a conjunct verb with a subject of its "
      <> "own, so a compound sentence: a second clause, Phase 3"
  }

-- | The word's relation refused by name, if it is.
relationRefusal ∷ SyntacticWord → Maybe Refusal
relationRefusal word
  | Array.elem word.relation clearNlpRelations = Just
      (refusalOf ClearNlpLabels word clearNlp)
  | Array.elem word.relation readRelations = Nothing
  | otherwise = Just (refusalOf UnsupportedRelation word unread)

refusalOf ∷ RefusalKind → SyntacticWord → String → Refusal
refusalOf kind word reason =
  { kind
  , culprit: WordAt word.id
  , says: show word.form <> " has the relation " <> word.relation <> reason
  }
