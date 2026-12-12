-- | Generated analyses with relative possessives and relative adverbs
-- | (P3-T02c ruling 6), one of each form in every set, each tagged with
-- | its form and the connectors it draws, placed on an antecedent as
-- | `Test.RelativeAnalysisGenerators` places a clause: "whose" on its
-- | clause's subject, with adjectives and a phrase on the subject and an
-- | adverb and phrases on the verb, hung deeper than its slant's foot;
-- | "whose" in a clause nested in a clause; "whose" in a clause on a
-- | fork's conjunct; "where" or "when" on a simple subject's clause with
-- | adverbs and phrases on its verb; on a compound subject's; with a
-- | direct object; with a subjective complement; with a relative clause
-- | nested in its subject; and with both an adverb and a phrase on its
-- | verb, always.
module Test.PossessiveAdverbGenerators
  ( possessiveAdverbForms
  , genPossessiveAdverbSet
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.Traversable (sequence)
import Domain.Grammar (Clause, Nominal)
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( NounModifier(..)
  , plainAdjective
  , plainAdverb
  )
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.LayoutGenerators (genLongWord)
import Test.QuickCheck.Gen (Gen, chooseInt, elements, vectorOf)
import Test.RelativeAnalysisGenerators
  ( Tagged
  , conjunctClauseOf
  , genNoun
  , genPhrase
  , placedClause
  )
import Test.RelativeBuilders
  ( clauseOf
  , clauseOn
  , compoundOf
  , nounPhrase
  , nounPhraseOn
  , partOf
  , single
  )

-- | Every form a set holds, in its order.
possessiveAdverbForms ∷ Array String
possessiveAdverbForms =
  [ "whose"
  , "whose, nested"
  , "whose, conjunct"
  , "where"
  , "where, compound subject"
  , "where, object"
  , "where, complement"
  , "where, nested in its subject"
  , "where, adverb and phrase"
  ]

-- | One analysis of each form.
genPossessiveAdverbSet ∷ Gen (Array Tagged)
genPossessiveAdverbSet = sequence
  [ tagged "whose" 1 <$> placedClause genWhoseClause
  , tagged "whose, nested" 2 <$> placedClause genNestedWhose
  , tagged "whose, conjunct" 1 <$> conjunctClauseOf genWhoseClause
  , tagged "where" 1 <$> placedClause (genWhereClause genNoun noObject)
  , tagged "where, compound subject" 1
      <$> placedClause (genWhereClause genCompound noObject)
  , tagged "where, object" 1
      <$> placedClause (genWhereClause genNoun (Just <$> genNoun))
  , tagged "where, complement" 1 <$> placedClause genWhereComplement
  , tagged "where, nested in its subject" 2
      <$> placedClause (genWhereClause genSubjectHolding noObject)
  , tagged "where, adverb and phrase" 1 <$> placedClause genWhereBoth
  ]
  where
  tagged form connectors analysis = { form, analysis, connectors }
  noObject = pure Nothing

-- | "whose N V": the subject with up to two adjectives and, some of the
-- | time, a phrase, after "whose"; the verb with an adverb and up to two
-- | phrases, some of the time.
genWhoseClause ∷ Gen Clause
genWhoseClause = whoseOf <$> genLongWord
  <*> (chooseInt 0 2 >>= flip vectorOf genAdjective)
  <*> (chooseInt 0 1 >>= flip vectorOf genNounPhrase)
  <*> genVerbModifiers
  <*> genLongWord
  where
  whoseOf noun adjectives phrases modifiers verb = clauseOf
    ( single (Noun noun)
        ([ RelativePossessive "whose" ] <> adjectives <> phrases)
    )
    (partOf [ verb ] modifiers Nothing Nothing)

-- | "that V N whose N V": "whose" in a clause on the outer clause's
-- | object.
genNestedWhose ∷ Gen Clause
genNestedWhose = nestedOf <$> genLongWord <*> genLongWord <*> genWhoseClause
  where
  nestedOf verb object inner = clauseOf (single (Relative "that") [])
    ( partOf [ verb ] [] (Just (single (Noun object) [ clauseOn inner ]))
        Nothing
    )

-- | "where S V [O]": the subject given, the verb with "where" first, or
-- | "when", and adverbs and phrases some of the time, an object if given.
genWhereClause ∷ Gen Nominal → Gen (Maybe Nominal) → Gen Clause
genWhereClause genSubject genObject = whereOf <$> genSubject
  <*> elements (NonEmptyArray.cons' "where" [ "when" ])
  <*> genVerbModifiers
  <*> genLongWord
  <*> genObject
  where
  whereOf subject adverb modifiers verb object = clauseOf subject
    ( partOf [ verb ] ([ VerbModifier.RelativeAdverb adverb ] <> modifiers)
        object
        Nothing
    )

-- | "where S V" with an adverb and one or two phrases on the same verb,
-- | always (correction 4, F4): the last form of a set, so the forms
-- | before it draw as they did.
genWhereBoth ∷ Gen Clause
genWhereBoth = bothOf <$> genNoun <*> genLongWord <*> genAdverb
  <*> (chooseInt 1 2 >>= flip vectorOf genPhrase)
  where
  bothOf subject verb adverb phrases = clauseOf subject
    ( partOf [ verb ]
        ([ VerbModifier.RelativeAdverb "where", adverb ] <> phrases)
        Nothing
        Nothing
    )

-- | "where S V A": a subjective complement, an adjective.
genWhereComplement ∷ Gen Clause
genWhereComplement = complementOf <$> genNoun <*> genLongWord <*> genLongWord
  where
  complementOf subject verb adjective = clauseOf subject
    ( partOf [ verb ] [ VerbModifier.RelativeAdverb "where" ] Nothing
        ( Just
            ( Subjective
                (Single (AdjectiveAttribute (plainAdjective adjective)))
            )
        )
    )

-- | "N and N": a compound subject, its upper tine above the line.
genCompound ∷ Gen Nominal
genCompound = compoundOf <$> (nounPhrase <<< Noun <$> genLongWord <*> pure [])
  <*> genLongWord
  <*> genLongWord

-- | A subject holding a relative clause of its own: "N who V".
genSubjectHolding ∷ Gen Nominal
genSubjectHolding = holding <$> genLongWord <*> genLongWord
  where
  holding noun verb = single (Noun noun)
    [ clauseOn
        ( clauseOf (single (Relative "who") [])
            (partOf [ verb ] [] Nothing Nothing)
        )
    ]

-- | Up to one adverb and up to two phrases on a verb.
genVerbModifiers ∷ Gen (Array VerbModifier)
genVerbModifiers = append <$> (chooseInt 0 1 >>= flip vectorOf genAdverb)
  <*> (chooseInt 0 2 >>= flip vectorOf genPhrase)

genAdverb ∷ Gen VerbModifier
genAdverb = VerbModifier.Adverb <<< plainAdverb <$> genLongWord

genAdjective ∷ Gen NounModifier
genAdjective = Adjective <<< plainAdjective <$> genLongWord

-- | A phrase on a noun.
genNounPhrase ∷ Gen NounModifier
genNounPhrase = nounPhraseOn <$> genLongWord <*> genNoun
