-- | The UD v2 relations and parts of speech the mapping reads (P2-T06
-- | ruling 3, P2-T06b ruling 1; Universal Dependencies, "Universal
-- | Dependency Relations" and "Universal POS tags"), each written once
-- | here.
module Features.FromDependencies.Relations
  ( subjects
  , conjunct
  , coordinator
  , preconjunct
  , sharable
  , correlatives
  , auxiliaries
  , object
  , verbAdverbs
  , obliques
  , nameParts
  , titleParts
  , determiner
  , adjectives
  , possessives
  , attributive
  , nominalModifier
  , caseMarker
  , apposition
  , adverbModifier
  , rootRelation
  , punctuationRelation
  , readRelations
  , pronoun
  , properNoun
  , verb
  , verbal
  , articles
  ) where

import Prelude

subjects ∷ Array String
subjects = [ "nsubj", "nsubj:pass" ]

-- | A later conjunct, on the first.
conjunct ∷ String
conjunct = "conj"

-- | A conjunction, on the conjunct it stands before.
coordinator ∷ String
coordinator = "cc"

-- | The first word of a correlative pair, on the first conjunct.
preconjunct ∷ String
preconjunct = "cc:preconj"

-- | The relations of a conjunct's dependent that may be shared by every
-- | conjunct (P2-T06b ruling 2).
sharable ∷ Array String
sharable =
  [ "amod", "nummod", "nmod", "nmod:poss", "advmod", "obj", "obl" ]
    <> [ "obl:agent", "compound" ]

-- | Each determiner that opens a correlative pair, in lower case, with the
-- | conjunction that closes it (P2-T06b ruling 1).
correlatives ∷ Array { opening ∷ String, closing ∷ String }
correlatives =
  [ { opening: "both", closing: "and" }
  , { opening: "either", closing: "or" }
  , { opening: "neither", closing: "nor" }
  ]

auxiliaries ∷ Array String
auxiliaries = [ "aux", "aux:pass" ]

object ∷ String
object = "obj"

-- | A verb's adverbs: `advmod`, and a phrasal verb's particle.
verbAdverbs ∷ Array String
verbAdverbs = [ "advmod", "compound:prt" ]

-- | A verb's prepositional phrases.
obliques ∷ Array String
obliques = [ "obl", "obl:agent" ]

-- | The parts of a name of any part of speech: "I" in "James I".
nameParts ∷ Array String
nameParts = [ "flat", "flat:name" ]

-- | The parts of a name when they are proper nouns: "King", "Mr.".
titleParts ∷ Array String
titleParts = [ "compound", "nmod:desc" ]

determiner ∷ String
determiner = "det"

adjectives ∷ Array String
adjectives = [ "amod", "nummod", "det:predet" ]

possessives ∷ Array String
possessives = [ "nmod:poss", "det:poss" ]

attributive ∷ String
attributive = "compound"

nominalModifier ∷ String
nominalModifier = "nmod"

caseMarker ∷ String
caseMarker = "case"

apposition ∷ String
apposition = "appos"

adverbModifier ∷ String
adverbModifier = "advmod"

rootRelation ∷ String
rootRelation = "root"

punctuationRelation ∷ String
punctuationRelation = "punct"

-- | Every relation the mapping reads somewhere.
readRelations ∷ Array String
readRelations = [ rootRelation, object, determiner, attributive ]
  <> [ nominalModifier, caseMarker, apposition, punctuationRelation ]
  <> [ conjunct, coordinator, preconjunct ]
  <> subjects
  <> auxiliaries
  <> verbAdverbs
  <> obliques
  <> nameParts
  <> titleParts
  <> adjectives
  <> possessives

pronoun ∷ String
pronoun = "PRON"

properNoun ∷ String
properNoun = "PROPN"

verb ∷ String
verb = "VERB"

-- | The tags of a word that would head a clause: a verb or an auxiliary.
verbal ∷ Array String
verbal = [ verb, "AUX" ]

-- | The articles, in lower case.
articles ∷ Array String
articles = [ "a", "an", "the" ]
