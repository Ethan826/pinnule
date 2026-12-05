-- | An analysis printed as the parse UD v2 writes for it (P2-T06b ruling
-- | 4), for the round trip; written in the test, apart from the mapper.
-- | Each word's own modifiers stand beside it: those before a noun
-- | (articles, adjectives, attributive nouns, possessives) before it, its
-- | phrases and appositive after it, a verb's object and modifiers after
-- | it, its auxiliaries just before it. A coordination's first conjunct
-- | heads the later ones (`conj`, each after its `cc` if the joiner is
-- | written), the correlative (`cc:preconj`), and what the conjuncts
-- | share: premodifiers before the
-- | first conjunct, a shared object and postmodifiers after the last, in
-- | the analysis's own order. A phrase's adverbs and its preposition
-- | (`case`) stand before its object's first conjunct.
module Test.Conllu.Printer (printedClause) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Grammar
  ( Clause
  , Predicate
  , PredicatePart
  , predicateParts
  , predicateShared
  , predicateSharedObject
  )
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Head (Head(..), headWords)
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
import Domain.Grammar.Possessive (Possessive, possessiveLabel)
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Conllu.Printed
  ( ItemPrinter
  , Printed(..)
  , coordinationItem
  , leaf
  , withDependents
  )

printedClause ∷ Clause → Printed
printedClause clause = case predicateParts clause.predicate of
  Single part → partItem "root" subjects [] part
  Coordinated coordinated →
    coordinationItem partItem "root" subjects [] coordinated shared
  where
  subjects = [ nominalItem "nsubj" [] [] clause.subject ]
  shared = predicateSharedOf clause.predicate

-- | A predicate's shared words: its adverbs before the first part, its
-- | object and phrases after the last.
predicateSharedOf
  ∷ Predicate → { before ∷ Array Printed, after ∷ Array Printed }
predicateSharedOf predicate =
  { before: map verbModifierPrinted sorted.yes
  , after: sharedObject <> map verbModifierPrinted sorted.no
  }
  where
  sorted = Array.partition isVerbPremodifier (predicateShared predicate)
  sharedObject = Array.fromFoldable
    (map (nominalItem "obj" [] []) (predicateSharedObject predicate))

-- | Nothing shared, as a coordination of modifiers has it.
noneShared ∷ { before ∷ Array Printed, after ∷ Array Printed }
noneShared = { before: [], after: [] }

-- | A verb, its last word, with its auxiliaries, its earlier words, just
-- | before it, and its object and modifiers after it.
partItem ∷ ItemPrinter PredicatePart
partItem relation before after part = Printed
  { form: NonEmptyArray.last part.verb.words
  , upos: "VERB"
  , relation
  , shared: false
  , before: before <> map auxiliary (NonEmptyArray.init part.verb.words)
  , after: Array.fromFoldable (map (nominalItem "obj" [] []) part.directObject)
      <> map verbModifierPrinted part.verb.modifiers
      <> after
  }
  where
  auxiliary word = leaf word "AUX" "aux"

nominalItem ∷ ItemPrinter Nominal
nominalItem relation before after nominal =
  case nominalConjuncts nominal of
    Single phrase → nounPhraseItem relation before after phrase
    Coordinated coordinated → coordinationItem nounPhraseItem relation before
      after
      coordinated
      shared
  where
  shared = sharedSplit (nominalShared nominal)

-- | Shared modifiers: premodifiers before, postmodifiers after.
sharedSplit
  ∷ Array NounModifier → { before ∷ Array Printed, after ∷ Array Printed }
sharedSplit shared =
  { before: map modifierPrinted sorted.yes
  , after: map modifierPrinted sorted.no
  }
  where
  sorted = Array.partition isPremodifier shared

nounPhraseItem ∷ ItemPrinter NounPhrase
nounPhraseItem relation before after phrase =
  headItem relation phrase.head
    (before <> map modifierPrinted sorted.yes)
    (map modifierPrinted sorted.no <> appositive <> after)
  where
  sorted = Array.partition isPremodifier phrase.modifiers
  appositive = Array.fromFoldable (map appositivePrinted phrase.appositive)

-- | The head's first word with the given dependents; a name's other words
-- | after it, `flat`.
headItem ∷ String → Head → Array Printed → Array Printed → Printed
headItem relation head before after = Printed
  { form: fromMaybe "" (Array.head words)
  , upos: uposOf head
  , relation
  , shared: false
  , before
  , after: map nameWord (Array.drop 1 words) <> after
  }
  where
  words = headWords head
  nameWord word = leaf word "PROPN" "flat"

uposOf ∷ Head → String
uposOf head = case head of
  Noun _ → "NOUN"
  Pronoun _ → "PRON"
  Name _ → "PROPN"

appositivePrinted ∷ Appositive → Printed
appositivePrinted appositive = case appositive of
  SimpleAppositive phrase → appositiveItem "appos" [] [] phrase
  CompoundAppositive compound → compoundAppositivePrinted compound

compoundAppositivePrinted ∷ CompoundAppositive → Printed
compoundAppositivePrinted compound = coordinationItem appositiveItem "appos"
  []
  []
  { first: compound.first, rest: compound.rest, correlative: Nothing }
  (sharedSplit compound.shared)

appositiveItem ∷ ItemPrinter AppositivePhrase
appositiveItem relation before after phrase = nounPhraseItem relation before
  after
  { head: phrase.head, modifiers: phrase.modifiers, appositive: Nothing }

modifierPrinted ∷ NounModifier → Printed
modifierPrinted modifier = modifierItem (relationOf modifier) [] [] modifier

modifierItem ∷ ItemPrinter NounModifier
modifierItem relation before after modifier = case modifier of
  Article word → withDependents (leaf word "DET" relation) before after
  Adjective adjective → adjectiveItem relation before after adjective
  AttributiveNoun word → withDependents (leaf word "NOUN" relation) before
    after
  Prepositional phrase → phraseItem relation before after phrase
  Coordinate coordinated → coordinationItem modifierItem relation before
    after
    coordinated
    noneShared
  Possessive possessive → possessiveItem relation before after possessive

adjectiveItem ∷ ItemPrinter AdjectivePhrase
adjectiveItem relation before after (AdjectivePhrase adjective) =
  withDependents (leaf adjective.word "ADJ" relation)
    (before <> map (adverbItem "advmod" [] []) adjective.modifiers)
    after

-- | A possessive as its one word, its own modifiers left out, as the
-- | round trip's analyses hold none.
possessiveItem ∷ ItemPrinter Possessive
possessiveItem relation before after possessive = withDependents
  (leaf (possessiveLabel possessive) "PRON" relation)
  before
  after

relationOf ∷ NounModifier → String
relationOf modifier = case modifier of
  Article _ → "det"
  Adjective _ → "amod"
  AttributiveNoun _ → "compound"
  Prepositional _ → "nmod"
  Coordinate coordinated → relationOf coordinated.first
  Possessive _ → "nmod:poss"

isPremodifier ∷ NounModifier → Boolean
isPremodifier modifier = case modifier of
  Prepositional _ → false
  Coordinate coordinated → isPremodifier coordinated.first
  _ → true

-- | A phrase: its adverbs and preposition before its object's first word.
phraseItem ∷ ItemPrinter PrepPhrase
phraseItem relation before after (PrepPhrase phrase) =
  nominalItem relation (before <> adverbs <> [ preposition ]) after
    phrase.object
  where
  adverbs = map (adverbItem "advmod" [] []) phrase.phraseModifiers
  preposition = leaf phrase.preposition.word "ADP" "case"

adverbItem ∷ ItemPrinter AdverbPhrase
adverbItem relation before after (AdverbPhrase adverb) = withDependents
  (leaf adverb.word "ADV" relation)
  (before <> map (adverbItem "advmod" [] []) adverb.modifiers)
  after

verbModifierPrinted ∷ VerbModifier → Printed
verbModifierPrinted modifier =
  verbModifierItem (verbRelationOf modifier) [] [] modifier

verbModifierItem ∷ ItemPrinter VerbModifier
verbModifierItem relation before after modifier = case modifier of
  VerbModifier.Adverb adverb → adverbItem relation before after adverb
  VerbModifier.Prepositional phrase → phraseItem relation before after
    phrase
  VerbModifier.Coordinate coordinated → coordinationItem verbModifierItem
    relation
    before
    after
    coordinated
    noneShared

verbRelationOf ∷ VerbModifier → String
verbRelationOf modifier = case modifier of
  VerbModifier.Adverb _ → "advmod"
  VerbModifier.Prepositional _ → "obl"
  VerbModifier.Coordinate coordinated → verbRelationOf coordinated.first

isVerbPremodifier ∷ VerbModifier → Boolean
isVerbPremodifier modifier = case modifier of
  VerbModifier.Adverb _ → true
  VerbModifier.Prepositional _ → false
  VerbModifier.Coordinate coordinated → isVerbPremodifier coordinated.first
