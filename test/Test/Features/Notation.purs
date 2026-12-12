-- | The notation rules against diagrams written by hand from the notation
-- | reference: a clause is one `Primary` baseline (2.1), the subject's
-- | slot, a `SubjectPredicate` divider that crosses it (2.2), the
-- | predicate's slot, and for a direct object a `DirectObject` divider
-- | standing on it and the object's slot (2.3). Modifiers hang from their
-- | word's slot on `Secondary` slants (2.6).
module Test.Features.Notation (notationSpec) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Slot
  )
import Domain.Grammar (Analysis)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier as Modifier
import Effect.Aff (Aff)
import Features.Notation (diagrams)
import Features.Validate (ValidationErrors)
import Test.CorpusAnalyses (highlyEnjoyable, veryQuietly)
import Test.Analyses
  ( adjective
  , adverb
  , adverbPhrase
  , adverbWith
  , analysisOf
  , clauseOf
  , clearThinking
  , coldRain
  , fallingIs
  , loveConquers
  , phrase
  , validated
  , verb
  )
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

notationSpec ∷ Spec Unit
notationSpec = describe "Features.Notation" do
  it "draws \"Love conquers.\"" $ deferred \_ → do
    drawn loveConquers `shouldEqual` Right
      ( NonEmptyArray.singleton
          (clause (slot "Love" [] []) [ predicateSlot (slot "conquers" [] []) ])
      )
  it "draws \"Clear thinking makes clear writing.\"" $ deferred \_ → do
    drawn clearThinking `shouldEqual` Right
      ( NonEmptyArray.singleton
          ( clause (slot "thinking" [] [ "Clear" ])
              [ predicateSlot (slot "makes" [] [])
              , objectSlot (slot "writing" [] [ "clear" ])
              ]
          )
      )
  it "draws \"The cold November rain is falling.\"" $ deferred \_ → do
    drawn coldRain `shouldEqual` Right
      ( NonEmptyArray.singleton
          ( clause (slot "rain" [] [ "The", "cold", "November" ])
              [ predicateSlot (slot "is" [ "falling" ] []) ]
          )
      )
  it "keeps the author's order of the verb's words and the modifiers"
    $ deferred \_ → do
        drawn fallingIs `shouldEqual` Right
          ( NonEmptyArray.singleton
              ( clause (slot "rain" [] [ "November", "The", "cold" ])
                  [ predicateSlot (slot "falling" [ "is" ] []) ]
              )
          )
  it "hangs each slot's modifiers from that slot, in the author's order"
    $ deferred \_ → do
        drawn modifiedEverywhere `shouldEqual` Right
          ( NonEmptyArray.singleton
              ( clause (slot "dog" [] [ "The", "big", "brown" ])
                  [ predicateSlot (slot "chases" [] [ "often", "eagerly" ])
                  , objectSlot (slot "ball" [] [ "the", "small", "red" ])
                  ]
              )
          )
  it "draws each alternative, in order" $ deferred \_ → do
    drawn objectOrAdverb `shouldEqual` Right
      ( NonEmptyArray.cons'
          ( clause (slot "Love" [] [])
              [ predicateSlot (slot "conquers" [] [])
              , objectSlot (slot "all" [] [])
              ]
          )
          [ clause (slot "Love" [] [])
              [ predicateSlot (slot "conquers" [] [ "all" ]) ]
          ]
      )
  it "hangs an adverb's adverb from the adverb's slant, by a slant"
    $ deferred \_ → do
        drawn veryQuietly `shouldEqual` Right
          ( NonEmptyArray.singleton
              ( clause (slot "leaves" [] [ "The" ])
                  [ predicateSlot
                      { words: NonEmptyArray.singleton "fall"
                      , branches: [ slantWith "quietly" [ plain "very" ] ]
                      , appositive: Nothing
                      , clauses: []
                      , port: NoPort
                      }
                  ]
              )
          )
  it "hangs an adjective's adverb from the adjective's slant" $ deferred \_ → do
    drawn highlyEnjoyable `shouldEqual` Right
      ( NonEmptyArray.singleton
          ( clause
              { words: NonEmptyArray.singleton "entertainment"
              , branches:
                  [ plain "A", slantWith "enjoyable" [ plain "highly" ] ]
              , appositive: Nothing
              , clauses: []
              , port: NoPort
              }
              [ predicateSlot (slot "was" [ "provided" ] []) ]
          )
      )
  it "hangs three levels, each from its principal, and siblings in order"
    (deferred hangsThreeLevels)

hangsThreeLevels ∷ Unit → Aff Unit
hangsThreeLevels _ =
  drawn stillMoreRapidlyToo `shouldEqual` Right
    ( NonEmptyArray.singleton
        ( clause (slot "We" [] [])
            [ predicateSlot
                { words: NonEmptyArray.singleton "travel"
                , branches:
                    [ plain "now"
                    , slantWith "rapidly"
                        [ slantWith "more" [ plain "still" ], plain "too" ]
                    ]
                , appositive: Nothing
                , clauses: []
                , port: NoPort
                }
            ]
        )
    )

-- | A slant with no dependents.
plain ∷ String → Branch
plain word = slantWith word []

-- | "We now travel still more rapidly too.", after HL 14.12 (corpus
-- | C03) with a second modifier of "rapidly" added, so that a principal
-- | has two dependents and a dependent has its own.
stillMoreRapidlyToo ∷ Analysis
stillMoreRapidlyToo = analysisOf "We now travel still more rapidly too." []
  ( clauseOf
      { head: Head.Pronoun "We", modifiers: [], appositive: Nothing }
      (verb "travel" [])
      Nothing
      [ adverb "now"
      , adverbWith "rapidly"
          [ adverbPhrase "more" [ adverbPhrase "still" [] ]
          , adverbPhrase "too" []
          ]
      ]
  )

drawn
  ∷ Analysis → Either (Variant (ValidationErrors ())) (NonEmptyArray Diagram)
drawn analysis = diagrams <$> validated analysis

clause ∷ Slot → Array { divider ∷ Divider, slot ∷ Part } → Diagram
clause first rest = ClauseDiagram { role: Primary, first: Plain first, rest }

-- | A slot from its words and the words on the slants below it.
slot ∷ String → Array String → Array String → Slot
slot word moreWords slanted =
  { words: NonEmptyArray.cons' word moreWords
  , branches: map (flip slantWith []) slanted
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }

-- | A slant from its word and the slants that hang from it by legs.
slantWith ∷ String → Array Branch → Branch
slantWith word dependents = Slant { role: Secondary, word, dependents }

predicateSlot ∷ Slot → { divider ∷ Divider, slot ∷ Part }
predicateSlot predicate =
  { divider: SubjectPredicate Primary, slot: Plain predicate }

objectSlot ∷ Slot → { divider ∷ Divider, slot ∷ Part }
objectSlot object = { divider: DirectObject Primary, slot: Plain object }

-- | "The big brown dog often eagerly chases the small red ball.", with
-- | distinct modifiers on the subject, the predicate and the object.
modifiedEverywhere ∷ Analysis
modifiedEverywhere = analysisOf
  ("The big brown dog often eagerly chases " <> "the small red ball.")
  []
  ( clauseOf
      ( phrase "dog"
          [ Modifier.Article "The"
          , adjective "big"
          , adjective "brown"
          ]
      )
      (verb "chases" [])
      ( Just
          ( phrase "ball"
              [ Modifier.Article "the"
              , adjective "small"
              , adjective "red"
              ]
          )
      )
      [ adverb "often", adverb "eagerly" ]
  )

-- | "Love conquers all.", with "all" first as the object, then as an
-- | adverb of the predicate.
objectOrAdverb ∷ Analysis
objectOrAdverb = analysisOf "Love conquers all."
  [ clauseOf (phrase "Love" []) (verb "conquers" []) Nothing
      [ adverb "all" ]
  ]
  ( clauseOf (phrase "Love" []) (verb "conquers" [])
      (Just { head: Head.Pronoun "all", modifiers: [], appositive: Nothing })
      []
  )
