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
  ( Branch(..)
  , Diagram(..)
  , Divider(..)
  , Role(..)
  , Slot
  )
import Domain.Grammar (Analysis)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier as Modifier
import Features.Notation (diagrams)
import Features.Validate (ValidationErrors)
import Test.Analyses
  ( analysisOf
  , clauseOf
  , clearThinking
  , coldRain
  , fallingIs
  , loveConquers
  , phrase
  , validated
  , verb
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

notationSpec ∷ Spec Unit
notationSpec = describe "Features.Notation" do
  it "draws \"Love conquers.\"" do
    drawn loveConquers `shouldEqual` Right
      ( NonEmptyArray.singleton
          (clause (slot "Love" [] []) [ predicateSlot (slot "conquers" [] []) ])
      )
  it "draws \"Clear thinking makes clear writing.\"" do
    drawn clearThinking `shouldEqual` Right
      ( NonEmptyArray.singleton
          ( clause (slot "thinking" [] [ "Clear" ])
              [ predicateSlot (slot "makes" [] [])
              , objectSlot (slot "writing" [] [ "clear" ])
              ]
          )
      )
  it "draws \"The cold November rain is falling.\"" do
    drawn coldRain `shouldEqual` Right
      ( NonEmptyArray.singleton
          ( clause (slot "rain" [] [ "The", "cold", "November" ])
              [ predicateSlot (slot "is" [ "falling" ] []) ]
          )
      )
  it "keeps the author's order of the verb's words and the modifiers" do
    drawn fallingIs `shouldEqual` Right
      ( NonEmptyArray.singleton
          ( clause (slot "rain" [] [ "November", "The", "cold" ])
              [ predicateSlot (slot "falling" [ "is" ] []) ]
          )
      )
  it "hangs each slot's modifiers from that slot, in the author's order" do
    drawn modifiedEverywhere `shouldEqual` Right
      ( NonEmptyArray.singleton
          ( clause (slot "dog" [] [ "The", "big", "brown" ])
              [ predicateSlot (slot "chases" [] [ "often", "eagerly" ])
              , objectSlot (slot "ball" [] [ "the", "small", "red" ])
              ]
          )
      )
  it "draws each alternative, in order" do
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

drawn
  ∷ Analysis → Either (Variant (ValidationErrors ())) (NonEmptyArray Diagram)
drawn analysis = diagrams <$> validated analysis

clause ∷ Slot → Array { divider ∷ Divider, slot ∷ Slot } → Diagram
clause first rest = ClauseDiagram { role: Primary, first, rest }

-- | A slot from its words and the words on the slants below it.
slot ∷ String → Array String → Array String → Slot
slot word moreWords slanted =
  { words: NonEmptyArray.cons' word moreWords, branches: map slant slanted }
  where
  slant branchWord = Slant { role: Secondary, word: branchWord }

predicateSlot ∷ Slot → { divider ∷ Divider, slot ∷ Slot }
predicateSlot predicate = { divider: SubjectPredicate Primary, slot: predicate }

objectSlot ∷ Slot → { divider ∷ Divider, slot ∷ Slot }
objectSlot object = { divider: DirectObject Primary, slot: object }

-- | "The big brown dog often eagerly chases the small red ball.", with
-- | distinct modifiers on the subject, the predicate and the object.
modifiedEverywhere ∷ Analysis
modifiedEverywhere = analysisOf
  ("The big brown dog often eagerly chases " <> "the small red ball.")
  []
  ( clauseOf
      ( phrase "dog"
          [ Modifier.Article "The"
          , Modifier.Adjective "big"
          , Modifier.Adjective "brown"
          ]
      )
      (verb "chases" [])
      ( Just
          ( phrase "ball"
              [ Modifier.Article "the"
              , Modifier.Adjective "small"
              , Modifier.Adjective "red"
              ]
          )
      )
      [ Modifier.Adverb "often", Modifier.Adverb "eagerly" ]
  )

-- | "Love conquers all.", with "all" first as the object, then as an
-- | adverb of the predicate.
objectOrAdverb ∷ Analysis
objectOrAdverb = analysisOf "Love conquers all."
  [ clauseOf (phrase "Love" []) (verb "conquers" []) Nothing
      [ Modifier.Adverb "all" ]
  ]
  ( clauseOf (phrase "Love" []) (verb "conquers" [])
      (Just { head: Head.Pronoun "all", modifiers: [] })
      []
  )
