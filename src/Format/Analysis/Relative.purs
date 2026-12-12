-- | Relative clauses in JSON v2 (P3-T02b rulings 2 and 3): a relative
-- | clause among a noun's modifiers, `{ "relativeClause": { "subject": …,
-- | "predicate": … } }`; a relative pronoun as a head, `{ "relative":
-- | "who" }`; an understood head wrapping the head it stands for,
-- | `{ "understood": { "relative": "that" } }`. Each refusal is at the
-- | path of the offending value, in `Domain.Grammar.RelativeWording`'s
-- | words. A relative clause's relative words are counted as its own
-- | decoders read them (correction 3, F2): the head decoder notes each
-- | relative word where one is admitted (`relativeWord`), so only a
-- | recognized head position counts, inside the decoders' depth limit,
-- | and a field the decoders refuse unread counts nothing; the clause
-- | then counts its notes and drops them, so a nested clause's word
-- | never counts for the clause around it (`counted`). A malformed field
-- | beside the count's refusal is reported with it, the notes being kept
-- | whether or not decoding failed.
module Format.Analysis.Relative
  ( relativeClauseKey
  , relativeKey
  , understoodKey
  , refusing
  , relativeWord
  , relativeModifier
  , counted
  , holdsClause
  , firstClauseIndex
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonArray, caseJsonObject)
import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Domain.Grammar.RelativeWording (hasOneRelative, needsOneRelative)
import Foreign.Object (Object)
import Foreign.Object as Object
import Format.Json
  ( Decoded
  , Decoder
  , Note
  , Path
  , foundOf
  , mapDecoder
  , noted
  , refusal
  , refuseAt
  , string
  )

relativeClauseKey ∷ String
relativeClauseKey = "relativeClause"

relativeKey ∷ String
relativeKey = "relative"

understoodKey ∷ String
understoodKey = "understood"

-- | Whatever is found, refused at its path as not `expected`.
refusing ∷ ∀ a. String → Decoder a
refusing expected = { expected, decode }
  where
  decode path json = refuseAt path expected (foundOf json)

-- | A relative word where one is admitted: the decoder given, its value
-- | noted at its path whether or not it decodes, as the clause around it
-- | counts it.
relativeWord ∷ ∀ a. Decoder a → Decoder a
relativeWord inner = inner { decode = decode }
  where
  decode path json = noted path json (inner.decode path json)

-- | A relative possessive or a relative adverb among modifiers, `{
-- | "relative": "whose" }` (P3-T02c ruling 2): its word, built as given,
-- | noted for the clause around it to count where the message is
-- | nothing; refused with the message otherwise.
relativeModifier ∷ ∀ a. (String → a) → Maybe String → Decoder a
relativeModifier build = maybe (relativeWord (mapDecoder build string))
  refusing

-- | Nothing, or the refusal of a relative clause at the path given, by
-- | the relative words noted in it: with none, at the clause; with two or
-- | more, at the second.
counted ∷ Path → Json → Array Note → Decoded Unit
counted path json notes = case Array.index notes 1 of
  Just second → secondRefused second
  Nothing
    | Array.null notes → refuseAt path needsOneRelative (foundOf json)
    | otherwise → pure unit
  where
  secondRefused second = refusal
    { path: second.path, expected: hasOneRelative, found: second.found }

-- | Whether a modifier, as written, is a relative clause.
holdsClause ∷ Json → Boolean
holdsClause = caseJsonObject false (Object.member relativeClauseKey)

-- | The index of the first relative clause among the modifiers written,
-- | if any.
firstClauseIndex ∷ Object Json → Maybe Int
firstClauseIndex object = Object.lookup "modifiers" object
  >>= caseJsonArray Nothing (Array.findIndex holdsClause)
