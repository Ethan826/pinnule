-- | Comparing analyses with complements (P2-T08 ruling 2, P3-T01 ruling
-- | 1): a complement is part of the canonical spelling, so a reply that
-- | differs from its reference only in a complement is told apart, at the
-- | complement's path.
module Test.Features.CompareComplements (compareComplementsSpec) where

import Prelude

import Data.Either (Either(..))
import Test.Deferred (deferred)
import Test.Features.CompareJson (clauses, withPredicate)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

compareComplementsSpec ∷ Spec Unit
compareComplementsSpec = describe "Features.Compare, complements" do
  it "an adjective complement's word" $ deferred \_ →
    clauses (withPredicate (isWith "{'adjective': 'vulgar'}"))
      (withPredicate (isWith "{'adjective': 'coarse'}"))
      `shouldEqual` Right
        [ predicatePath ".subjectiveComplement.adjective.word" ]
  it "a complement present on one side" $ deferred \_ →
    clauses (withPredicate (isWith "{'adjective': 'vulgar'}"))
      (withPredicate "{'verb': {'words': ['is']}}")
      `shouldEqual` Right [ predicatePath ".subjectiveComplement" ]
  it "a subjective against an objective complement" $ deferred \_ →
    clauses (withPredicate (madeWith "subjectiveComplement" ""))
      (withPredicate (madeWith "objectiveComplement" objectField))
      `shouldEqual` Right
        [ predicatePath ".directObject"
        , predicatePath ".objectiveComplement"
        , predicatePath ".subjectiveComplement"
        ]
  it "a shared complement present on one side" $ deferred \_ →
    clauses (withPredicate (sharing ", 'sharedComplement': {'adjective': 'x'}"))
      (withPredicate (sharing ""))
      `shouldEqual` Right [ predicatePath ".sharedComplement" ]
  where
  isWith attribute = "{'verb': {'words': ['is']}, 'subjectiveComplement': "
    <> attribute
    <> "}"
  madeWith field object = "{'verb': {'words': ['made']}" <> object <> ", '"
    <> field
    <> "': {'head': {'noun': 'queen'}}}"
  objectField = ", 'directObject': {'head': {'noun': 'V'}}"
  sharing extra = "{'conjuncts': [{'verb': {'words': ['tastes']}}, "
    <> "{'verb': {'words': ['smells']}}], "
    <> "'joiners': [{'conjunction': 'and'}]"
    <> extra
    <> "}"

predicatePath ∷ String → String
predicatePath rest = "alternatives[0].predicate" <> rest
