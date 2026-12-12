-- | The head of a noun phrase in JSON v2 (P2-T01 ruling 1, P2-T05 ruling
-- | 1, P3-T02b ruling 2): `{ "noun": "Love" }`, `{ "pronoun": "She" }`, a
-- | name, `{ "name": ["St.", "Paul"] }`, a non-empty array of words, each
-- | not empty and holding no whitespace of any kind Unicode names, a thin
-- | space included (review F4); a relative pronoun, `{ "relative": "who"
-- | }`; or an understood head wrapping the head it stands for, `{
-- | "understood": { "relative": "that" } }`. Where the head stands says
-- | what is admitted (ruling 3): a relative word only inside a relative
-- | clause, never in an appositive or a possessive, each refused with the
-- | message the place gives at the relative word's path; an understood
-- | head only as a relative word, or as a noun whose noun phrase holds a
-- | relative clause, any other refused at its own path; the word it
-- | stands for is refused at its path where a written word would be
-- | malformed (correction 5, F3).
module Format.Analysis.Head
  ( HeadPlace
  , apartHead
  , possessiveHead
  , headDecoder
  ) where

import Prelude

import Data.Argonaut.Core (caseJsonString)
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Tuple (Tuple(..))
import Domain.Grammar.Head (Head)
import Domain.Grammar.Head as Head
import Domain.Grammar.RelativePrecedence (isWhose)
import Domain.Grammar.RelativeWording
  ( relativeWordHere
  , understoodHere
  , writeWhose
  )
import Domain.Grammar.Word (NameWord, isMalformedWord, mkNameWord)
import Format.Analysis.Relative
  ( refusing
  , relativeKey
  , relativeWord
  , understoodKey
  )
import Format.Json
  ( Decoder
  , foundOf
  , keyedOf
  , mapDecoder
  , nonEmptyArrayOf
  , refined
  , refuseAt
  , string
  )

-- | What a head's place admits: a relative word, or the message that
-- | refuses one there; and whether an understood noun stands for the
-- | antecedent of a relative clause there.
type HeadPlace = { relative ∷ Maybe String, understoodNoun ∷ Boolean }

-- | What a name with no words lacks.
nameExpected ∷ String
nameExpected = "at least one word"

-- | What each word of a name must be.
wordExpected ∷ String
wordExpected = "a word: not empty, with no whitespace"

-- | A name's words.
nameWords ∷ Decoder (NonEmptyArray NameWord)
nameWords =
  nonEmptyArrayOf nameExpected (refined wordExpected mkNameWord string)

-- | What an understood head's word must be: what a written word must be,
-- | as validation holds one (`Domain.Grammar.Word.isMalformedWord`).
understoodExpected ∷ String
understoodExpected =
  "a word: not empty, with no whitespace, ending in no punctuation but "
    <> "one period"

-- | An understood head's word, refused at its path where a written one
-- | would be malformed (P3-T02b correction 5, F3); it is not written, so
-- | validation never compares it with the sentence.
understoodWord ∷ Decoder String
understoodWord = refined understoodExpected wellFormed string
  where
  wellFormed word
    | isMalformedWord word = Nothing
    | otherwise = Just word

-- | The head of an appositive or a possessive, where no relative word
-- | and no understood head is drawn yet.
apartHead ∷ Decoder Head
apartHead = headDecoder
  { relative: Just relativeWordHere, understoodNoun: false }

-- | The head of a possessive, where "whose" is refused with the message
-- | given, if any, and otherwise told how to be written (P3-T02c ruling
-- | 3); any other relative word as at an appositive's head.
possessiveHead ∷ Maybe String → Decoder Head
possessiveHead refusal = keyedOf
  ( NonEmptyArray.cons' (Tuple "noun" (mapDecoder Head.Noun string))
      [ Tuple "pronoun" (mapDecoder Head.Pronoun string)
      , Tuple "name" (mapDecoder Head.Name nameWords)
      , Tuple relativeKey (relativeHeadRefused refusal)
      , Tuple understoodKey (mapDecoder Head.Understood (understoodIn place))
      ]
  )
  []
  where
  place = { relative: Just relativeWordHere, understoodNoun: false }

headDecoder ∷ HeadPlace → Decoder Head
headDecoder place = keyedOf
  ( NonEmptyArray.cons' (Tuple "noun" (mapDecoder Head.Noun string))
      [ Tuple "pronoun" (mapDecoder Head.Pronoun string)
      , Tuple "name" (mapDecoder Head.Name nameWords)
      , Tuple relativeKey (relativeIn string place)
      , Tuple understoodKey (mapDecoder Head.Understood (understoodIn place))
      ]
  )
  []

-- | A relative word at a possessive's head, refused: "whose" with the
-- | message given, or as written in the wrong place; any other word as
-- | not drawn there.
relativeHeadRefused ∷ Maybe String → Decoder Head
relativeHeadRefused refusal = { expected: relativeWordHere, decode }
  where
  decode path json = refuseAt path (messageFor json) (foundOf json)
  messageFor json
    | caseJsonString false isWhose json = fromMaybe writeWhose refusal
    | otherwise = relativeWordHere

-- | A relative pronoun, its word read by the decoder given, noted for the
-- | clause around it to count, or its refusal where the place refuses
-- | one.
relativeIn ∷ Decoder String → HeadPlace → Decoder Head
relativeIn word place = maybe (relativeWord (mapDecoder Head.Relative word))
  refusing
  place.relative

-- | The head an understood one stands for: a relative word, as the place
-- | admits one, or a noun where it stands for an antecedent, each word
-- | held to the rules a written one meets; any other head refused at its
-- | path.
understoodIn ∷ HeadPlace → Decoder Head
understoodIn place = keyedOf
  ( NonEmptyArray.cons' (Tuple relativeKey (relativeIn understoodWord place))
      [ Tuple "noun" noun ]
  )
  [ Tuple "pronoun" (refusing understoodHere)
  , Tuple "name" (refusing understoodHere)
  , Tuple understoodKey (refusing understoodHere)
  ]
  where
  noun
    | place.understoodNoun = mapDecoder Head.Noun understoodWord
    | otherwise = refusing understoodHere
