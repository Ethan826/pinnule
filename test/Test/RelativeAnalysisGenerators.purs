-- | Generated analyses with relative clauses (P3-T02b), one of each form
-- | in every set, each tagged with its form and the connectors it draws:
-- | a relative pronoun as the clause's subject, as its object, as a
-- | phrase's object, understood as its object, a clause inside a clause,
-- | a clause on the first conjunct of a compound subject (a fork's
-- | conjunct), and a phrase's object with one or two phrases after its
-- | phrase (correction 3, F1). The antecedent stands as the sentence's
-- | subject, its object or a phrase's object on its verb, with up to two
-- | adjectives; the clause's verb carries a phrase some of the time. And
-- | a long clause on a one-word subject. Words are 1 to 30 code points
-- | (`genLongWord`), written out so that every analysis validates.
module Test.RelativeAnalysisGenerators
  ( Tagged
  , everyForm
  , genRelativeSet
  , genLongClause
  , placedClause
  , conjunctClauseOf
  , genNoun
  , genPhrase
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Data.Traversable (sequence)
import Domain.Grammar
  ( Analysis
  , Clause
  , ComplementedPart
  , Nominal
  , NounPhrase
  , predicateWords
  )
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( NounModifier(..)
  , plainAdjective
  , singleNominal
  )
import Domain.Grammar.NounWords (nominalWords)
import Domain.Grammar.VerbModifier (VerbModifier)
import Test.LayoutGenerators (genLongWord)
import Test.QuickCheck.Gen (Gen, chooseInt, elements, vectorOf)
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , compoundOf
  , nounPhrase
  , partOf
  , phraseOn
  , single
  )

-- | A generated analysis, its form, and how many connectors it draws.
type Tagged = { form ∷ String, analysis ∷ Analysis, connectors ∷ Int }

-- | The antecedent, a noun with up to two adjectives, given its clause.
type Antecedent = Clause → NounPhrase

-- | The antecedent, its clause, and the sentence's other words: its verb,
-- | a subject for when the antecedent is not one, and a preposition.
type Parts =
  { antecedent ∷ Antecedent
  , clause ∷ Clause
  , verb ∷ String
  , other ∷ Nominal
  , preposition ∷ String
  }

-- | A clause's verb: its word and its modifiers.
type VerbParts = { words ∷ Array String, modifiers ∷ Array VerbModifier }

-- | Where the antecedent stands in the sentence's clause.
data Place = AsSubject | AsObject | AsPhraseObject

-- | Every form a set holds, in its order.
everyForm ∷ Array String
everyForm =
  [ "subject"
  , "object"
  , "phrase object"
  , "understood"
  , "nested"
  , "conjunct"
  , "phrase object, then phrases"
  ]

-- | One analysis of each form.
genRelativeSet ∷ Gen (Array Tagged)
genRelativeSet = sequence
  [ tagged "subject" 1 <$> placed (clauseWith who)
  , tagged "object" 1 <$> placed (objectClause whom <$> genNoun <*> genVerb)
  , tagged "phrase object" 1 <$> placed (genPhraseObjectClause 0)
  , tagged "understood" 1
      <$> placed (objectClause understood <$> genNoun <*> genVerb)
  , tagged "nested" 2 <$> placed genNestedClause
  , tagged "conjunct" 1 <$> genConjunctClause
  , tagged "phrase object, then phrases" 1
      <$> placed (chooseInt 1 2 >>= genPhraseObjectClause)
  ]
  where
  tagged form connectors analysis = { form, analysis, connectors }
  placed genClause = onAntecedent <$> genPlace <*> genParts genClause
  who = single (Relative "who") []
  whom = single (Relative "whom") []
  understood = single (Understood (Relative "that")) []

-- | A long clause on a one-word subject.
genLongClause ∷ Gen Analysis
genLongClause = longOf <$> genLongWord <*> genLongWord <*> genLongWord
  <*> (chooseInt 2 4 >>= flip vectorOf genPhrase)
  <*> genNoun
  where
  longOf subject verb mainVerb phrases object = sentenceOf
    (single (Noun subject) [ clauseOn (longClause verb phrases object) ])
    (bareVerb mainVerb)
  longClause verb phrases object = clauseOf (single (Relative "who") [])
    (partOf [ verb ] phrases (Just object) Nothing)

-- | The clause generated on an antecedent at a generated place.
placedClause ∷ Gen Clause → Gen Analysis
placedClause genClause = onAntecedent <$> genPlace <*> genParts genClause

genPlace ∷ Gen Place
genPlace = elements (NonEmptyArray.cons' AsSubject [ AsObject, AsPhraseObject ])

-- | The sentence with the clause on an antecedent standing at the place.
onAntecedent ∷ Place → Parts → Analysis
onAntecedent place parts = sentenceOf (subjectAt place parts)
  (partAt place parts)

subjectAt ∷ Place → Parts → Nominal
subjectAt place parts = case place of
  AsSubject → antecedentOf parts
  _ → parts.other

partAt ∷ Place → Parts → ComplementedPart
partAt place parts = case place of
  AsSubject → bareVerb parts.verb
  AsObject → objectPart parts
  AsPhraseObject → phrasePart parts

antecedentOf ∷ Parts → Nominal
antecedentOf parts = singleNominal (parts.antecedent parts.clause)

objectPart ∷ Parts → ComplementedPart
objectPart parts = partOf [ parts.verb ] [] (Just (antecedentOf parts)) Nothing

phrasePart ∷ Parts → ComplementedPart
phrasePart parts =
  partOf [ parts.verb ] [ phraseOn parts.preposition (antecedentOf parts) ]
    Nothing
    Nothing

bareVerb ∷ String → ComplementedPart
bareVerb verb = partOf [ verb ] [] Nothing Nothing

genParts ∷ Gen Clause → Gen Parts
genParts genClause = partsOf <$> genAntecedent <*> genClause <*> genLongWord
  <*> genNoun
  <*> genLongWord
  where
  partsOf antecedent clause verb other preposition =
    { antecedent, clause, verb, other, preposition }

genAntecedent ∷ Gen Antecedent
genAntecedent = antecedentWith <$> genLongWord
  <*> (chooseInt 0 2 >>= flip vectorOf genLongWord)
  where
  antecedentWith noun adjectives clause = nounPhrase (Noun noun)
    (map (Adjective <<< plainAdjective) adjectives <> [ clauseOn clause ])

-- | A relative pronoun as a phrase's object, as many phrases as given
-- | after its phrase on the clause's verb.
genPhraseObjectClause ∷ Int → Gen Clause
genPhraseObjectClause after = phraseClause <$> genNoun <*> genLongWord
  <*> genLongWord
  <*> vectorOf after genPhrase
  where
  phraseClause subject verb preposition later = clauseOf subject
    ( partOf [ verb ]
        (Array.cons (phraseOn preposition (single (Relative "which") [])) later)
        Nothing
        Nothing
    )

genNestedClause ∷ Gen Clause
genNestedClause = nested <$> genLongWord <*> genAntecedent <*> genLongWord
  <*> genNoun
  where
  nested verb inner innerVerb object = clauseOf that
    ( partOf [ verb ] []
        (Just (singleNominal (inner (innerClause innerVerb object))))
        Nothing
    )
  innerClause verb object = clauseOf that
    (partOf [ verb ] [] (Just object) Nothing)
  that = single (Relative "that") []

-- | "N who V and N V.": the clause on the first conjunct.
genConjunctClause ∷ Gen Analysis
genConjunctClause = conjunctClauseOf (clauseWith (single (Relative "who") []))

-- | "N … V and N V.": the clause generated on the first conjunct.
conjunctClauseOf ∷ Gen Clause → Gen Analysis
conjunctClauseOf genClause = conjunctOf <$> genParts genClause <*> genLongWord
  <*> genLongWord
  where
  conjunctOf parts joiner second = sentenceOf
    (compoundOf (parts.antecedent parts.clause) joiner second)
    (bareVerb parts.verb)

-- | A clause of the subject given, its verb with a phrase some of the
-- | time.
clauseWith ∷ Nominal → Gen Clause
clauseWith subject = clauseOf subject <$> (partWithout <$> genVerb)
  where
  partWithout verb = partOf verb.words verb.modifiers Nothing Nothing

-- | A clause of the subject, the verb and the object given.
objectClause ∷ Nominal → Nominal → VerbParts → Clause
objectClause object subject verb = clauseOf subject
  (partOf verb.words verb.modifiers (Just object) Nothing)

genVerb ∷ Gen VerbParts
genVerb = verbOf <$> genLongWord <*> (chooseInt 0 1 >>= flip vectorOf genPhrase)
  where
  verbOf word modifiers = { words: [ word ], modifiers }

genPhrase ∷ Gen VerbModifier
genPhrase = phraseOn <$> genLongWord <*> genNoun

genNoun ∷ Gen Nominal
genNoun = nounOf <$> genLongWord
  <*> (chooseInt 0 1 >>= flip vectorOf genLongWord)
  where
  nounOf noun adjectives = single (Noun noun)
    (map (Adjective <<< plainAdjective) adjectives)

-- | The sentence of the subject and the part, written out from its tree.
sentenceOf ∷ Nominal → ComplementedPart → Analysis
sentenceOf subject part = analysisOf (joinWith " " words <> ".") clause
  where
  clause = clauseOf subject part
  words = nominalWords clause.subject <> predicateWords clause.predicate
