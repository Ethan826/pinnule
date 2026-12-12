-- | Clauses with relative possessives and relative adverbs built in code,
-- | outside the smart constructor, for `Test.Domain.RelativePossessiveAdverb`
-- | to hold to it (P3-T02c rulings 1 and 3).
module Test.PossessiveAdverbClauses
  ( whoseOwner
  , withHead
  , whoseSleeps
  , menSleep
  , iSaw
  , ofWhose
  , sharedOnSubject
  , conjunctOnSubject
  , twoParts
  , objectParts
  , possessed
  , inAppositive
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Grammar
  ( Clause
  , ComplementedPart
  , Nominal
  , Predicate
  , mkComplementedPredicate
  )
import Domain.Grammar.Coordination
  ( Compound(..)
  , CompoundErrors
  , Joiner(..)
  )
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( Appositive(..)
  , NounModifier(..)
  , NounPhrase
  , mkNominal
  , singleNominal
  )
import Domain.Grammar.Possessive as Possession
import Domain.Grammar.PredicateFailure (PredicateErrors)
import Domain.Grammar.VerbModifier (VerbModifier)
import Test.RelativeBuilders
  ( clauseOf
  , nounPhrase
  , nounPhraseOn
  , partOf
  , refusedByMistake
  , single
  )

-- | "whose owner called", with the subject's modifiers given after
-- | "whose", or in its place if the first list is not empty.
whoseOwner ∷ Array NounModifier → Array NounModifier → Clause
whoseOwner instead after = clauseOf (single (Noun "owner") modifiers)
  (partOf [ "called" ] [] Nothing Nothing)
  where
  modifiers
    | instead == [] = Array.cons (RelativePossessive "whose") after
    | otherwise = instead <> after

-- | The clause with the head given on its subject, "whose" after it.
withHead ∷ Head → Clause → Clause
withHead head clause = clause
  { subject = single head [ RelativePossessive "whose" ] }

-- | "whose owner sleeps", the verb's modifiers given.
whoseSleeps ∷ Array VerbModifier → Clause
whoseSleeps modifiers = clauseOf
  (single (Noun "owner") [ RelativePossessive "whose" ])
  (partOf [ "sleeps" ] modifiers Nothing Nothing)

-- | "men sleep", the verb's modifiers given.
menSleep ∷ Array VerbModifier → Clause
menSleep modifiers = clauseOf (single (Noun "men") [])
  (partOf [ "sleep" ] modifiers Nothing Nothing)

-- | "I saw owner", the object's modifiers given.
iSaw ∷ Array NounModifier → Clause
iSaw modifiers = clauseOf (single (Pronoun "I") [])
  (partOf [ "saw" ] [] (Just (single (Noun "owner") modifiers)) Nothing)

-- | "a friend of owner called", the phrase's object's modifiers given.
ofWhose ∷ Array NounModifier → Clause
ofWhose modifiers = clauseOf
  (single (Noun "friend") [ ofOwner ])
  (partOf [ "called" ] [] Nothing Nothing)
  where
  ofOwner = nounPhraseOn "of" (single (Noun "owner") modifiers)

-- | "cat and dog called", the shared modifiers given.
sharedOnSubject ∷ Array NounModifier → Clause
sharedOnSubject shared = clauseOf
  (catAndDog (nounPhrase (Noun "cat") []) shared)
  (partOf [ "called" ] [] Nothing Nothing)

-- | "cat and dog called", the first conjunct's modifiers given.
conjunctOnSubject ∷ Array NounModifier → Clause
conjunctOnSubject modifiers = clauseOf
  (catAndDog (nounPhrase (Noun "cat") modifiers) [])
  (partOf [ "called" ] [] Nothing Nothing)

catAndDog ∷ NounPhrase → Array NounModifier → Nominal
catAndDog first shared = either refused identity
  ( mkNominal
      { conjuncts: Coordinated
          { first
          , rest: NonEmptyArray.singleton
              { joiner: Conjunction "and", item: nounPhrase (Noun "dog") [] }
          , correlative: Nothing
          }
      , shared
      }
  )
  where
  refused ∷ Variant (CompoundErrors ()) → Nominal
  refused = refusedByMistake "a nominal"

-- | "I sat and slept", the first part's modifiers and the shared ones
-- | given.
twoParts ∷ Array VerbModifier → Array VerbModifier → Clause
twoParts own shared = { subject: single (Pronoun "I") [], predicate }
  where
  predicate = either refused identity
    ( mkComplementedPredicate
        { parts: Coordinated
            { first: partOf [ "sat" ] own Nothing Nothing
            , rest: NonEmptyArray.singleton
                { joiner: Conjunction "and"
                , item: partOf [ "slept" ] [] Nothing Nothing ∷ ComplementedPart
                }
            , correlative: Nothing
            }
        , sharedObject: Nothing
        , sharedComplement: Nothing
        , shared
        }
    )

  refused ∷ Variant (PredicateErrors ()) → Predicate
  refused = refusedByMistake "a predicate"

-- | "I fed and washed owner": a compound predicate, "owner" with the
-- | modifiers given as its first part's own object, or as the object
-- | its parts share.
objectParts ∷ Boolean → Array NounModifier → Clause
objectParts shared modifiers = { subject: single (Pronoun "I") [], predicate }
  where
  owner = Just (single (Noun "owner") modifiers)
  own = if shared then Nothing else owner
  predicate = either refused identity
    ( mkComplementedPredicate
        { parts: Coordinated
            { first: partOf [ "fed" ] [] own Nothing
            , rest: NonEmptyArray.singleton
                { joiner: Conjunction "and"
                , item:
                    partOf [ "washed" ] [] Nothing Nothing
                      ∷ ComplementedPart
                }
            , correlative: Nothing
            }
        , sharedObject: if shared then owner else Nothing
        , sharedComplement: Nothing
        , shared: []
        }
    )

  refused ∷ Variant (PredicateErrors ()) → Predicate
  refused = refusedByMistake "a predicate"

-- | "whose owner called", the word given written as a possessive's head.
possessed ∷ String → Clause
possessed word = whoseOwner
  [ Possessive (Possession.Possessive { head: Relative word, modifiers: [] }) ]
  []

-- | "Rex, dog whose, called".
inAppositive ∷ Clause
inAppositive = clauseOf
  ( singleNominal
      ( (nounPhrase (Noun "Rex") [])
          { appositive = Just
              ( SimpleAppositive
                  { head: Noun "dog"
                  , modifiers: [ RelativePossessive "whose" ]
                  }
              )
          }
      )
  )
  (partOf [ "called" ] [] Nothing Nothing)
