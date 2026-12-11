-- | Relative words inside a conjunct of a compound part, built in code
-- | (P3-T02b correction 5, F1, owner ruling R10; correction 6, F1, owner
-- | ruling R11), as `Test.Format.AnalysisRelativeCompound` decodes them,
-- | at the same paths: the smart constructor refuses each at its value,
-- | heading either conjunct of a compound subject, of a compound object
-- | and of compound attributes, or in a phrase on one; the joined and the
-- | appositive's refusals win inside a conjunct; a relative clause nested
-- | in a conjunct counts its own relative, not the outer clause's; and
-- | validation finds one in the sentence's own clause in a compound part.
module Test.Domain.RelativeCompound (relativeCompoundSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), maybe')
import Data.Variant (Variant, inj)
import Domain.Grammar (Clause)
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..), Joiner(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( Appositive(..)
  , Nominal
  , NounPhrase
  , mkNominal
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.Relative
  ( RelativeClause
  , RelativeErrors
  , RelativeFailure(..)
  , mkRelativeClause
  )
import Domain.Grammar.RelativeWords (Found(..))
import Features.Validate
  ( ValidAnalysis
  , ValidationErrors
  , ValidationFailure(..)
  , validate
  )
import Partial.Unsafe (unsafeCrashWith)
import Test.Deferred (deferred)
import Test.Format.AnalysisRelativeCompoundJson
  ( appositivePath
  , complementPath
  , joinedPath
  , objectPath
  , phraseObjectPath
  , subjectFirstPath
  , subjectSecondPath
  )
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , nameOf
  , nounPhrase
  , nounPhraseOn
  , partOf
  , refusedByMistake
  , single
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type Refused = Either (Variant (RelativeErrors ())) RelativeClause

type Validated = Either (Variant (ValidationErrors ())) ValidAnalysis

relativeCompoundSpec ∷ Spec Unit
relativeCompoundSpec =
  describe "relative words in compound parts, in code (R10, R11)" do
    it "refuses one in a compound subject's second conjunct, at its value" do
      mkRelativeClause (called mary who)
        `shouldEqual` refusedWith
          [ RelativeWordCompound subjectSecondPath, NoRelativeWord ]
    it "refuses one in a compound subject's first conjunct, at its value" do
      mkRelativeClause (called who mary)
        `shouldEqual` refusedWith
          [ RelativeWordCompound subjectFirstPath, NoRelativeWord ]
    it "refuses one in a compound object's conjunct" do
      mkRelativeClause marySawAnnAndWhom
        `shouldEqual` refusedWith
          [ RelativeWordCompound objectPath, NoRelativeWord ]
    it "refuses one in a compound complement's conjunct" do
      mkRelativeClause maryWasWhoAndAnn
        `shouldEqual` refusedWith
          [ RelativeWordCompound complementPath, NoRelativeWord ]
    it "refuses one in a phrase on a compound subject's conjunct (R11)" do
      mkRelativeClause (called friendsOfWhom mary)
        `shouldEqual` refusedWith
          [ RelativeWordCompound phraseObjectPath, NoRelativeWord ]
    it "lets the joined refusal win inside a conjunct (R11, R9)" do
      mkRelativeClause (called friendsJoined mary)
        `shouldEqual` refusedWith
          [ RelativeWordJoined joinedPath, NoRelativeWord ]
    it "lets the appositive's refusal win inside a conjunct (R11)" do
      mkRelativeClause (called maryWho (nounPhrase (nameOf [ "Ann" ]) []))
        `shouldEqual` refusedWith
          [ RelativeWordHere appositivePath, NoRelativeWord ]
    it "counts a clause nested in a conjunct's relative for that clause" do
      mkRelativeClause (called mary friendsWhoCalled)
        `shouldEqual` refusedWith [ NoRelativeWord ]
    it "finds one in the sentence's clause in a compound part"
      $ deferred \_ →
          validate (analysisOf "Mary and who called." (called mary who))
            `shouldEqual` misplaced "subject.conjuncts[1].head.relative"
              CompoundWord

mary ∷ NounPhrase
mary = nounPhrase (nameOf [ "Mary" ]) []

who ∷ NounPhrase
who = nounPhrase (Relative "who") []

friendsOfWhom ∷ NounPhrase
friendsOfWhom = nounPhrase (Noun "friends")
  [ nounPhraseOn "of" (single (Relative "whom") []) ]

-- | "friends of whom and of Ann"
friendsJoined ∷ NounPhrase
friendsJoined = nounPhrase (Noun "friends")
  [ Modifier.Coordinate
      { first: nounPhraseOn "of" (single (Relative "whom") [])
      , rest: NonEmptyArray.singleton
          { joiner: Conjunction "and"
          , item: nounPhraseOn "of" (single (nameOf [ "Ann" ]) [])
          }
      , correlative: Nothing
      }
  ]

-- | "Mary, who,"
maryWho ∷ NounPhrase
maryWho = (nounPhrase (nameOf [ "Mary" ]) [])
  { appositive = Just (SimpleAppositive { head: Relative "who", modifiers: [] })
  }

-- | "friends who called", the relative clause holding its own relative.
friendsWhoCalled ∷ NounPhrase
friendsWhoCalled = nounPhrase (Noun "friends")
  [ clauseOn
      ( clauseOf (single (Relative "who") [])
          (partOf [ "called" ] [] Nothing Nothing)
      )
  ]

-- | Two noun phrases joined by "and".
joined ∷ ∀ a. a → a → Compound a
joined first second = Coordinated
  { first
  , rest: NonEmptyArray.singleton { joiner: Conjunction "and", item: second }
  , correlative: Nothing
  }

compound ∷ NounPhrase → NounPhrase → Nominal
compound first second = either (refusedByMistake "a nominal") identity
  (mkNominal { conjuncts: joined first second, shared: [] })

-- | "… and … called", the two noun phrases given.
called ∷ NounPhrase → NounPhrase → Clause
called first second = clauseOf (compound first second)
  (partOf [ "called" ] [] Nothing Nothing)

-- | "Mary saw Ann and whom"
marySawAnnAndWhom ∷ Clause
marySawAnnAndWhom = clauseOf (single (nameOf [ "Mary" ]) [])
  ( partOf [ "saw" ] []
      (Just (compound (nounPhrase (nameOf [ "Ann" ]) []) whomPhrase))
      Nothing
  )
  where
  whomPhrase = nounPhrase (Relative "whom") []

-- | "Mary was who and Ann"
maryWasWhoAndAnn ∷ Clause
maryWasWhoAndAnn = clauseOf (single (nameOf [ "Mary" ]) [])
  (partOf [ "was" ] [] Nothing (Just complement))
  where
  complement = Subjective
    ( joined (NounAttribute who)
        (NounAttribute (nounPhrase (nameOf [ "Ann" ]) []))
    )

-- | The sentence refused for the one relative word found at the path.
misplaced ∷ String → Found → Validated
misplaced path found = Left
  ( inj (Proxy ∷ Proxy "invalidAnalysis")
      ( NonEmptyArray.singleton
          (MisplacedRelative { alternative: 0, path, found })
      )
  )

refusedWith ∷ Array RelativeFailure → Refused
refusedWith failures = maybe' none refusal (NonEmptyArray.fromArray failures)
  where
  refusal found = Left (inj (Proxy ∷ Proxy "relativeFailure") found)
  none _ = unsafeCrashWith "a test expected a refusal with no failure"
