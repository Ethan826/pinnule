-- | Comparing two decoded analyses (P2-T08 ruling 2): nodes of different
-- | kinds, lists of different lengths, and the alternatives matched as a
-- | multiset.
module Test.Features.CompareKinds (kindsSpec, alternativesSpec) where

import Prelude

import Data.Either (Either(..))
import Data.String (joinWith)
import Test.Deferred (deferred)
import Test.Features.CompareJson
  ( clauses
  , compared
  , compound
  , document
  , modified
  , sharing
  , subjectPath
  , withPredicate
  , withSubject
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

kindsSpec ∷ Spec Unit
kindsSpec = describe "kinds" do
  it "a noun head against a name gives the head only" $ deferred \_ →
    clauses (withSubject "{'head': {'noun': 'Paul'}}")
      (withSubject "{'head': {'name': ['St.', 'Paul']}}")
      `shouldEqual` Right [ subjectPath ".head" ]
  it "a head of another kind and a new modifier give both" $ deferred \_ →
    clauses (withSubject "{'head': {'noun': 'Paul'}}")
      ( withSubject
          ( "{'head': {'name': ['St.', 'Paul']}, "
              <> "'modifiers': [{'article': 'the'}]}"
          )
      )
      `shouldEqual` Right [ subjectPath ".head", subjectPath ".modifiers" ]
  it "two articles swapped give both articles' paths" $ deferred \_ →
    clauses (withSubject (modified "[{'article': 'a'}, {'article': 'the'}]"))
      (withSubject (modified "[{'article': 'the'}, {'article': 'a'}]"))
      `shouldEqual` Right
        [ subjectPath ".modifiers[0].article"
        , subjectPath ".modifiers[1].article"
        ]
  it "an article and an adjective swapped give both items' paths"
    $ deferred \_ →
        clauses
          (withSubject (modified "[{'article': 'the'}, {'adjective': 'cold'}]"))
          (withSubject (modified "[{'adjective': 'cold'}, {'article': 'the'}]"))
          `shouldEqual` Right
            [ subjectPath ".modifiers[0]", subjectPath ".modifiers[1]" ]
  it "a grown coordination gives its conjuncts and joiners only"
    $ deferred \_ →
        clauses (withSubject (compound "")) (withSubject grown)
          `shouldEqual` Right
            [ subjectPath ".conjuncts", subjectPath ".joiners" ]
  it "a single predicate against a compound one" $ deferred \_ →
    clauses (withPredicate "{'verb': {'words': ['took']}}")
      (withPredicate (sharing "{'head': {'noun': 'rank'}}"))
      `shouldEqual` Right [ "alternatives[0].predicate" ]
  where
  grown = "{'conjuncts': [{'head': {'noun': 'a'}}, {'head': {'noun': 'b'}}, "
    <> "{'head': {'noun': 'c'}}], "
    <> "'joiners': [{'understood': 'and'}, {'conjunction': 'and'}]}"

alternativesSpec ∷ Spec Unit
alternativesSpec = describe "alternatives" do
  it "matches two alternatives in the other order" $ deferred \_ →
    compared (document "S." [ first, second ]) (document "S." [ second, first ])
      `shouldEqual` Right []
  it "names a replaced alternative on both sides" $ deferred \_ →
    compared (document "S." [ first, second ]) (document "S." [ first, third ])
      `shouldEqual` Right [ "alternatives[1]", "reference alternatives[1]" ]
  it "counts a repeated alternative" $ deferred \_ →
    [ compared (document "S." [ first ]) (document "S." [ first, first ])
    , compared (document "S." [ first, first ]) (document "S." [ first ])
    ]
      `shouldEqual`
        [ Right [ "alternatives[1]" ], Right [ "reference alternatives[1]" ] ]
  it "names a sentence that differs in its final punctuation" $ deferred \_ →
    [ compared (document "S." [ first ]) (document "S!" [ first ])
    , compared (document "S." [ first, second ])
        (document "S!" [ first, second ])
    ]
      `shouldEqual` [ Right [ "sentence" ], Right [ "sentence" ] ]
  it "sorts index 10 before index 2" $ deferred \_ →
    clauses (withSubject (modified (articles "a" "a")))
      (withSubject (modified (articles "the" "an")))
      `shouldEqual` Right
        [ subjectPath ".modifiers[10].article"
        , subjectPath ".modifiers[2].article"
        ]
  where
  first = withSubject "{'head': {'noun': 'a'}}"
  second = withSubject "{'head': {'noun': 'b'}}"
  third = withSubject "{'head': {'noun': 'c'}}"
  articles atTwo atTen = "["
    <> joinWith ", " (map (article atTwo atTen) indices)
    <> "]"
  indices = [ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 ]
  article atTwo atTen index
    | index == 2 = "{'article': '" <> atTwo <> "'}"
    | index == 10 = "{'article': '" <> atTen <> "'}"
    | otherwise = "{'article': 'x'}"
