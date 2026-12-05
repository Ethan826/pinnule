-- | What the round trip's generator (`Test.Conllu.RoundTripGenerators`)
-- | builds its analyses from: coordinations whose joiners the bridge can
-- | read back, the optional and repeated parts, and the words.
module Test.Conllu.RoundTripParts
  ( genCoordinated
  , optional
  , upTo
  , whenGen
  , nouns
  , verbs
  , auxiliaries
  , adjectives
  , attributives
  , articles
  , adverbs
  , intensifiers
  , phraseAdverbs
  , prepositions
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (or)
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import Domain.Grammar.Coordination (Coordinated, Joiner(..))
import Test.QuickCheck.Gen (Gen, chooseInt, elements, frequency, vectorOf)

-- | Two or three items, each later one after a joiner: written, or
-- | understood as the list's written conjunction ("and" if it writes
-- | none); a correlative only where allowed, when one is written.
genCoordinated ∷ ∀ a. Gen a → Boolean → Gen (Coordinated a)
genCoordinated genItem allowsCorrelative = do
  pair ← elements pairs
  first ← genItem
  later ← chooseInt 1 2
  items ← NonEmptyArray.cons' <$> genItem <*> vectorOf (later - 1) genItem
  written ← vectorOf later (elements (NonEmptyArray.cons' true [ false ]))
  correlative ←
    if allowsCorrelative && or written then optional (pure pair.opening)
    else pure Nothing
  pure (coordinatedOf pair.closing first items written correlative)

-- | The coordination, each gap's joiner written or understood as given.
coordinatedOf
  ∷ ∀ a
  . String
  → a
  → NonEmptyArray a
  → Array Boolean
  → Maybe String
  → Coordinated a
coordinatedOf word first items written correlative =
  { first, rest: NonEmptyArray.mapWithIndex gapAt items, correlative }
  where
  understood = if or written then word else "and"
  gapAt index item = { joiner: joinerAt index, item }
  joinerAt index
    | Array.index written index == Just true = Conjunction word
    | otherwise = Understood understood

-- | Nothing, or one value, as often.
optional ∷ ∀ a. Gen a → Gen (Maybe a)
optional genValue = frequency
  ( NonEmptyArray.cons' (Tuple 1.0 (pure Nothing))
      [ Tuple 1.0 (Just <$> genValue) ]
  )

-- | Up to the count of values.
upTo ∷ ∀ a. Int → Gen a → Gen (Array a)
upTo most genValue = chooseInt 0 most >>= flip vectorOf genValue

-- | A value when the condition holds.
whenGen ∷ ∀ a. Boolean → Gen a → Gen (Maybe a)
whenGen holds genValue = if holds then Just <$> genValue else pure Nothing

-- | The correlative pairs: the opening word, and the conjunction.
pairs ∷ NonEmptyArray { opening ∷ String, closing ∷ String }
pairs = NonEmptyArray.cons' { opening: "both", closing: "and" }
  [ { opening: "either", closing: "or" } ]

nouns ∷ NonEmptyArray String
nouns = NonEmptyArray.cons' "cats" [ "dogs", "owls", "hats", "parks" ]

verbs ∷ NonEmptyArray String
verbs = NonEmptyArray.cons' "sing" [ "dance", "play" ]

-- | The auxiliaries a predicate part's verb may have before it.
auxiliaries ∷ NonEmptyArray String
auxiliaries = NonEmptyArray.cons' "can" [ "will", "must" ]

adjectives ∷ NonEmptyArray String
adjectives = NonEmptyArray.cons' "red" [ "old", "small" ]

attributives ∷ NonEmptyArray String
attributives = NonEmptyArray.cons' "stone" [ "garden" ]

articles ∷ NonEmptyArray String
articles = NonEmptyArray.cons' "the" [ "a" ]

adverbs ∷ NonEmptyArray String
adverbs = NonEmptyArray.cons' "often" [ "slowly" ]

intensifiers ∷ NonEmptyArray String
intensifiers = NonEmptyArray.cons' "very" [ "quite" ]

phraseAdverbs ∷ NonEmptyArray String
phraseAdverbs = NonEmptyArray.cons' "only" [ "just" ]

prepositions ∷ NonEmptyArray String
prepositions = NonEmptyArray.cons' "in" [ "with", "on" ]
