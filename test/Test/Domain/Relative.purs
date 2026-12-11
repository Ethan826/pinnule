-- | The relative clause's invariant (P3-T02b ruling 1): exactly one
-- | relative word, written or understood, outside the relative clauses
-- | nested in it, each failure at its path from the clause's own; and an
-- | understood head, drawn in parentheses and never counted as written.
module Test.Domain.Relative (relativeDomainSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either, isRight)
import Data.Maybe (Maybe(..), maybe')
import Data.Variant (Variant, inj)
import Domain.Grammar (Clause, Nominal, NounPhrase, simplePredicate)
import Domain.Grammar.Head (Head(..), headLabel, headWords)
import Domain.Grammar.Modifier
  ( Appositive(..)
  , NounModifier(..)
  , PrepPhrase(..)
  , singleNominal
  )
import Domain.Grammar.NounWords (nounPhraseWords)
import Domain.Grammar.Relative
  ( RelativeClause
  , RelativeErrors
  , RelativeFailure(..)
  , mkRelativeClause
  , relativeFailurePath
  )
import Domain.Grammar.VerbModifier as VerbModifier
import Partial.Unsafe (unsafeCrashWith)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

relativeDomainSpec ∷ Spec Unit
relativeDomainSpec = describe "Domain.Grammar.Relative" do
  it "accepts one relative word, the clause's subject" do
    isRight (checked thatTouchPitch) `shouldEqual` true
  it "refuses a clause with no relative word, at the clause itself" do
    checked iSawHim `shouldEqual` refusedWith [ NoRelativeWord ]
  it "refuses a second relative word, written then understood, at it" do
    checked (withObject (head (Understood (Relative "that"))) whoSaw)
      `shouldEqual` refusedWith
        [ SecondRelativeWord "predicate.directObject.head.understood.relative" ]
  it "finds a relative word as a phrase's object in a verb's modifiers" do
    checked (withPhrase (Relative "whom") whoSaw)
      `shouldEqual` refusedWith
        [ SecondRelativeWord
            "predicate.verb.modifiers[0].phrase.object.head.relative"
        ]
  it "counts a nested clause's relative word for that clause alone" do
    isRight (checked (thatBit (manWith ownsTheFarm))) `shouldEqual` true
  it "refuses an outer clause whose only relative word is nested" do
    checked (dogBit (manWith ownsTheFarm))
      `shouldEqual` refusedWith [ NoRelativeWord ]
  it "refuses a relative word in an appositive, then counts none" do
    checked (appositiveRelative iSawHim)
      `shouldEqual` refusedWith
        [ RelativeWordHere "subject.appositive.head.relative"
        , NoRelativeWord
        ]
  it "names each failure's path, the clause's own for a missing word" do
    map relativeFailurePath
      [ NoRelativeWord, SecondRelativeWord "a.b", RelativeWordHere "c" ]
      `shouldEqual` [ "", "a.b", "c" ]
  it "draws an understood word in parentheses and counts none of it" do
    headLabel (Understood (Relative "that")) `shouldEqual` "(that)"
    headLabel (Understood (Noun "thing")) `shouldEqual` "(thing)"
    headWords (Understood (Relative "that")) `shouldEqual` []
    nounPhraseWords (head (Understood (Noun "thing")))
      `shouldEqual` []
  it "counts a written relative word as any word" do
    headWords (Relative "which") `shouldEqual` [ "which" ]

type Refused = Either (Variant (RelativeErrors ())) RelativeClause

checked ∷ Clause → Refused
checked = mkRelativeClause

refusedWith ∷ Array RelativeFailure → Refused
refusedWith failures = maybe' none refusal (NonEmptyArray.fromArray failures)
  where
  refusal found = Left (inj (Proxy ∷ Proxy "relativeFailure") found)
  none _ = unsafeCrashWith "a test expected a refusal with no failure"

head ∷ Head → NounPhrase
head word = { head: word, modifiers: [], appositive: Nothing }

single ∷ Head → Nominal
single word = singleNominal (head word)

clause ∷ Nominal → String → Maybe Nominal → Clause
clause subject verb directObject =
  { subject
  , predicate: simplePredicate
      { verb: { words: NonEmptyArray.singleton verb, modifiers: [] }
      , directObject
      }
  }

-- | "that touch pitch"
thatTouchPitch ∷ Clause
thatTouchPitch = clause (single (Relative "that")) "touch"
  (Just (single (Noun "pitch")))

-- | "I saw him"
iSawHim ∷ Clause
iSawHim = clause (single (Pronoun "I")) "saw" (Just (single (Pronoun "him")))

-- | "who saw"
whoSaw ∷ Clause
whoSaw = clause (single (Relative "who")) "saw" Nothing

withObject ∷ NounPhrase → Clause → Clause
withObject object found = clause found.subject "saw"
  (Just (singleNominal object))

withPhrase ∷ Head → Clause → Clause
withPhrase object found = found
  { predicate = simplePredicate
      { verb:
          { words: NonEmptyArray.singleton "saw"
          , modifiers: [ VerbModifier.Prepositional (phraseOf object) ]
          }
      , directObject: Nothing
      }
  }

phraseOf ∷ Head → PrepPhrase
phraseOf object = PrepPhrase
  { preposition: { word: "to", modifiers: [] }
  , object: single object
  , phraseModifiers: []
  }

-- | "that owns the farm"
ownsTheFarm ∷ Clause
ownsTheFarm = clause (single (Relative "that")) "owns"
  (Just (single (Noun "farm")))

manWith ∷ Clause → Nominal
manWith inner = singleNominal
  { head: Noun "man"
  , modifiers: [ RelativeClause (relativeOf inner) ]
  , appositive: Nothing
  }

-- | "that bit the man …"
thatBit ∷ Nominal → Clause
thatBit object = clause (single (Relative "that")) "bit" (Just object)

-- | "the dog bit the man …", with no relative word of its own.
dogBit ∷ Nominal → Clause
dogBit object = clause (single (Noun "dog")) "bit" (Just object)

appositiveRelative ∷ Clause → Clause
appositiveRelative found = found
  { subject = singleNominal
      { head: Pronoun "I"
      , modifiers: []
      , appositive: Just
          (SimpleAppositive { head: Relative "who", modifiers: [] })
      }
  }

relativeOf ∷ Clause → RelativeClause
relativeOf inner = either refusedByMistake identity (mkRelativeClause inner)
  where
  refusedByMistake ∷ Variant (RelativeErrors ()) → RelativeClause
  refusedByMistake _ = unsafeCrashWith "a test built an invalid clause"
