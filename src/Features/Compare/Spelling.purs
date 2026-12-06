-- | An analysis in the canonical spelling of JSON v2 (P2-T08 ruling 2):
-- | the format as it reads with every optional part written out in full,
-- | whether or not a document wrote it so. An adjective, an adverb and a
-- | preposition are word objects; every `modifiers` list and a compound's
-- | `shared` is present, empty when there are none; a coordination is its
-- | `conjuncts` and `joiners` arrays and its optional `correlative`; a
-- | single-valued optional part is absent or present. Each node has a
-- | kind, so that two nodes of different kinds in one place can be told
-- | apart. The spelling is the owner's ruling; it has no published source.
module Features.Compare.Spelling (sentenceSpelling) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Tuple (Tuple(..))
import Domain.Grammar
  ( Predicate
  , PredicatePart
  , Sentence(..)
  , Verb
  , predicateParts
  , predicateShared
  , predicateSharedObject
  )
import Domain.Grammar.Coordination
  ( Compound(..)
  , Coordinated
  , Joiner(..)
  , coordinatedItems
  )
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , Appositive(..)
  , AppositivePhrase
  , CompoundAppositive
  , Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , nominalConjuncts
  , nominalShared
  )
import Domain.Grammar.Possessive (Possessive, PossessiveModifier(..))
import Domain.Grammar.Possessive as Possessive
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Domain.Grammar.Word (NameWord, nameWordText)
import Features.Compare.Node (Spelling(..), keyed, node, optional)

-- | A modified word: its word and its adverbs.
type Modified = { word ∷ String, modifiers ∷ Array AdverbPhrase }

-- | One alternative: a clause of a subject and a predicate.
sentenceSpelling ∷ Sentence → Spelling
sentenceSpelling (SimpleSentence clause) = node "clause"
  [ Tuple "subject" (nominalSpelling clause.subject)
  , Tuple "predicate" (predicateSpelling clause.predicate)
  ]

-- | A single predicate as its part; a compound one as a coordination of
-- | parts with what they share.
predicateSpelling ∷ Predicate → Spelling
predicateSpelling predicate = case predicateParts predicate of
  Single part → partSpelling part
  Coordinated coordinated → compoundPredicate predicate coordinated

-- | The predicate's parts as a coordination, with what they share.
compoundPredicate ∷ Predicate → Coordinated PredicatePart → Spelling
compoundPredicate predicate coordinated = node "compound"
  ( coordinationFields partSpelling coordinated
      <>
        [ Tuple "shared" (verbModifiers (predicateShared predicate))
        , Tuple "sharedObject"
            (optional nominalSpelling (predicateSharedObject predicate))
        ]
  )

partSpelling ∷ PredicatePart → Spelling
partSpelling part = node "part"
  [ Tuple "verb" (verbSpelling part.verb)
  , Tuple "directObject" (optional nominalSpelling part.directObject)
  ]

verbSpelling ∷ Verb → Spelling
verbSpelling verb = node "verb"
  [ Tuple "words" (Items (map Text (NonEmptyArray.toArray verb.words)))
  , Tuple "modifiers" (verbModifiers verb.modifiers)
  ]

-- | A single nominal as its noun phrase; a compound one as a
-- | coordination with its shared modifiers.
nominalSpelling ∷ Nominal → Spelling
nominalSpelling nominal = case nominalConjuncts nominal of
  Single phrase → nounPhraseSpelling phrase
  Coordinated coordinated → compoundNominal nominal coordinated

-- | The nominal's noun phrases as a coordination, with their shared
-- | modifiers.
compoundNominal ∷ Nominal → Coordinated NounPhrase → Spelling
compoundNominal nominal coordinated = node "compound"
  ( coordinationFields nounPhraseSpelling coordinated
      <> [ Tuple "shared" (nounModifiers (nominalShared nominal)) ]
  )

nounPhraseSpelling ∷ NounPhrase → Spelling
nounPhraseSpelling phrase = node "nounPhrase"
  ( phraseFields { head: phrase.head, modifiers: phrase.modifiers }
      <> [ Tuple "appositive" (optional appositiveSpelling phrase.appositive) ]
  )

appositiveSpelling ∷ Appositive → Spelling
appositiveSpelling appositive = case appositive of
  SimpleAppositive phrase → node "nounPhrase" (phraseFields phrase)
  CompoundAppositive compound → compoundAppositiveSpelling compound

-- | Its noun phrases and joiners, as a coordination with no correlative,
-- | and its shared modifiers.
compoundAppositiveSpelling ∷ CompoundAppositive → Spelling
compoundAppositiveSpelling compound = node "compound"
  [ Tuple "conjuncts" (Items (map phraseSpelling items))
  , Tuple "joiners" (Items (map (joinerSpelling <<< _.joiner) rest))
  , Tuple "shared" (nounModifiers compound.shared)
  ]
  where
  rest = NonEmptyArray.toArray compound.rest
  items = [ compound.first ] <> map _.item rest
  phraseSpelling phrase = node "nounPhrase" (phraseFields phrase)

phraseFields ∷ AppositivePhrase → Array (Tuple String Spelling)
phraseFields phrase =
  [ Tuple "head" (headSpelling phrase.head)
  , Tuple "modifiers" (nounModifiers phrase.modifiers)
  ]

headSpelling ∷ Head → Spelling
headSpelling head = case head of
  Noun word → keyed "noun" (Text word)
  Pronoun word → keyed "pronoun" (Text word)
  Name words → keyed "name" (nameSpelling words)

-- | A name's words, in order.
nameSpelling ∷ NonEmptyArray NameWord → Spelling
nameSpelling words = Items (map nameText (NonEmptyArray.toArray words))
  where
  nameText word = Text (nameWordText word)

nounModifiers ∷ Array NounModifier → Spelling
nounModifiers modifiers = Items (map nounModifierSpelling modifiers)

nounModifierSpelling ∷ NounModifier → Spelling
nounModifierSpelling modifier = case modifier of
  Article word → keyed "article" (Text word)
  Adjective (AdjectivePhrase adjective) → keyed "adjective"
    (wordObject adjective)
  AttributiveNoun word → keyed "noun" (Text word)
  Prepositional phrase → keyed "phrase" (prepPhraseSpelling phrase)
  Coordinate coordinated →
    keyed "coordinated" (coordinationOf nounModifierSpelling coordinated)
  Possessive possessive → keyed "possessive" (possessiveSpelling possessive)

verbModifiers ∷ Array VerbModifier → Spelling
verbModifiers modifiers = Items (map verbModifierSpelling modifiers)

verbModifierSpelling ∷ VerbModifier → Spelling
verbModifierSpelling modifier = case modifier of
  VerbModifier.Adverb adverb → adverbSpelling adverb
  VerbModifier.Prepositional phrase →
    keyed "phrase" (prepPhraseSpelling phrase)
  VerbModifier.Coordinate coordinated →
    keyed "coordinated" (coordinationOf verbModifierSpelling coordinated)

prepPhraseSpelling ∷ PrepPhrase → Spelling
prepPhraseSpelling (PrepPhrase phrase) = node "phrase"
  [ Tuple "preposition" (wordObject phrase.preposition)
  , Tuple "object" (nominalSpelling phrase.object)
  , Tuple "modifiers" (adverbs phrase.phraseModifiers)
  ]

possessiveSpelling ∷ Possessive → Spelling
possessiveSpelling (Possessive.Possessive possessive) = node "possessive"
  [ Tuple "head" (headSpelling possessive.head)
  , Tuple "modifiers"
      (Items (map possessiveModifierSpelling possessive.modifiers))
  ]

possessiveModifierSpelling ∷ PossessiveModifier → Spelling
possessiveModifierSpelling modifier = case modifier of
  PossessiveArticle word → keyed "article" (Text word)
  PossessiveAdjective (AdjectivePhrase adjective) →
    keyed "adjective" (wordObject adjective)
  PossessiveNoun word → keyed "noun" (Text word)
  NestedPossessive possessive →
    keyed "possessive" (possessiveSpelling possessive)

adverbs ∷ Array AdverbPhrase → Spelling
adverbs modifiers = Items (map adverbSpelling modifiers)

adverbSpelling ∷ AdverbPhrase → Spelling
adverbSpelling (AdverbPhrase adverb) = keyed "adverb" (wordObject adverb)

-- | A word written as an object: the word and its adverbs.
wordObject ∷ Modified → Spelling
wordObject modified = node "word"
  [ Tuple "word" (Text modified.word)
  , Tuple "modifiers" (adverbs modified.modifiers)
  ]

-- | A coordination of modifiers, as its own object.
coordinationOf ∷ ∀ a. (a → Spelling) → Coordinated a → Spelling
coordinationOf itemSpelling coordinated =
  node "coordination" (coordinationFields itemSpelling coordinated)

-- | A coordination's conjuncts, its joiners and its correlative.
coordinationFields
  ∷ ∀ a. (a → Spelling) → Coordinated a → Array (Tuple String Spelling)
coordinationFields itemSpelling coordinated =
  [ Tuple "conjuncts" (Items (map itemSpelling items))
  , Tuple "joiners" (Items (map (joinerSpelling <<< _.joiner) rest))
  , Tuple "correlative" (optional Text coordinated.correlative)
  ]
  where
  items = NonEmptyArray.toArray (coordinatedItems coordinated)
  rest = NonEmptyArray.toArray coordinated.rest

joinerSpelling ∷ Joiner → Spelling
joinerSpelling joiner = case joiner of
  Conjunction word → keyed "conjunction" (Text word)
  Understood word → keyed "understood" (Text word)
