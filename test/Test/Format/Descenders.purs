-- | Decoding a font's `descenders.json` and matching it against its
-- | `metrics.json` (P2-T04d ruling 2): a malformed file, a record out of
-- | order or named twice, a bound out of range, and a pair that disagrees
-- | are each a failure, never a font without descenders.
module Test.Format.Descenders (descendersDecodingSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (maybe)
import Data.String (joinWith)
import Data.Variant (Variant, inj)
import Domain.Font (FontTable, familyOf)
import Format.Font
  ( DescendersErrors
  , DescendersFailure(..)
  , decodeFont
  )
import Format.Json (DecodeFailure)
import Format.Metrics (MetricsErrors)
import Test.Deferred (deferred)
import Test.Format.MetricsInstance (builtFromInstance, tableOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type Outcome =
  Either (Variant (MetricsErrors (DescendersErrors ()))) String

descendersDecodingSpec ∷ Spec Unit
descendersDecodingSpec = describe "Format.Font, the descenders" do
  it "builds the font from a matching pair" $ deferred \_ →
    decoded (descendersWith [ jRecord ]) `shouldEqual` Right "T"
  it "refuses descenders that are not JSON" $ deferred \_ →
    decoded "{ \"id\": " `shouldEqual` undecodable
      { path: ""
      , expected: "JSON"
      , found: "Unexpected end of JSON input"
      }
  it "refuses a record named twice, at the second" $ deferred \_ →
    decoded (descendersWith [ jRecord, jRecord ]) `shouldEqual` undecodable
      { path: "descenders[1].codePoint"
      , expected: "a code point greater than the record's before it"
      , found: "106"
      }
  it "refuses a record out of order, where it stands" $ deferred \_ →
    decoded (descendersWith [ lRecord, jRecord ]) `shouldEqual` undecodable
      { path: "descenders[1].codePoint"
      , expected: "a code point greater than the record's before it"
      , found: "106"
      }
  it "refuses a record with a field beyond its four, as the fonts gate does"
    $ deferred \_ →
        decoded (descendersWith [ withName ]) `shouldEqual` undecodable
          { path: "descenders[0].name"
          , expected: "no such field"
          , found: "\"j\""
          }
  it "refuses a depth of zero, a right before the left, and a surrogate"
    (deferred refusesBounds)
  it "reads bounds past 32 bits, as far as the fonts gate's safe integers"
    $ deferred \_ → do
        decoded (descendersWith [ record 106 "-2147483649" "2147483648" "1" ])
          `shouldEqual` Right "T"
        decoded (descendersWith [ record 106 "0" "1" "9007199254740991" ])
          `shouldEqual` Right "T"
  it "refuses a bound beyond the whole numbers it reads" $ deferred \_ →
    decoded (descendersWith [ record 106 "0" "9007199254740993" "1" ])
      `shouldEqual` undecodable
        { path: "descenders[0].right"
        , expected: "a whole number"
        , found: "9007199254740992"
        }
  it "refuses a pair that disagrees, naming each disagreement"
    $ deferred \_ →
        decoded (descendersOf "u" "1001" "g" "700" [ record 120 "0" "1" "1" ])
          `shouldEqual` mismatched
            [ "id is \"u\", but metrics.json's is \"t\""
            , "unitsPerEm is 1001, but metrics.json's is 1000"
            , "builtFrom.font is \"g\", but metrics.json's is \"f\""
            , "builtFrom.instance is { axes: (fromFoldable []), weight:"
                <> " (Just (FontWeight 700)) }, but metrics.json's is"
                <> " { axes: (fromFoldable []), weight: (Just"
                <> " (FontWeight 400)) }"
            , "code point 120 has no advance in metrics.json"
            ]
  where
  jRecord = record 106 "-20" "157" "287"
  lRecord = record 108 "0" "1" "1"
  withName = """{ "codePoint": 106, "depth": 287, "left": -20, """
    <> "\"name\": \"j\", \"right\": 157 }"
  refusesBounds _ = do
    decoded (descendersWith [ record 106 "-20" "157" "0" ])
      `shouldEqual` undecodable
        { path: "descenders[0].depth"
        , expected: "a whole number of one or more"
        , found: "0"
        }
    decoded (descendersWith [ record 106 "5" "4" "1" ])
      `shouldEqual` undecodable
        { path: "descenders[0].right"
        , expected: "a whole number at least the record's left"
        , found: "4"
        }
    decoded (descendersWith [ record 55296 "0" "1" "1" ])
      `shouldEqual` undecodable
        { path: "descenders[0].codePoint"
        , expected: "a Unicode scalar value"
        , found: "55296"
        }

-- | The font decoded from `tableOf`'s minimal metrics, which advance L
-- | and j, and the descenders given; its family, or the failures.
decoded ∷ String → Outcome
decoded descenders = map familyOf closed
  where
  metrics = tableOf "1000" "800" """{ "76": 584, "106": 226 }"""
    (builtFromInstance """{ "wght": 400 }""")
  closed =
    decodeFont { metrics, descenders }
      ∷ Either (Variant (MetricsErrors (DescendersErrors ()))) FontTable

-- | Descenders matching `decoded`'s metrics, with the records given.
descendersWith ∷ Array String → String
descendersWith records = descendersOf "t" "1000" "f" "400" records

-- | Descenders with the id, units per em, font hash, weight and records.
descendersOf
  ∷ String → String → String → String → Array String → String
descendersOf id perEm font weight records =
  """{ "builtFrom": { "font": """ <> show font
    <> """, "instance": { "wght": """
    <> weight
    <> """ } }, "descenders": ["""
    <> joinWith ", " records
    <> """], "id": """
    <> show id
    <> """, "unitsPerEm": """
    <> perEm
    <> " }"

record ∷ Int → String → String → String → String
record codePoint left right depth =
  """{ "codePoint": """ <> show codePoint
    <> """, "depth": """
    <> depth
    <> """, "left": """
    <> left
    <> """, "right": """
    <> right
    <> " }"

undecodable ∷ DecodeFailure → Outcome
undecodable failure = Left
  ( inj (Proxy ∷ Proxy "unusableDescenders")
      (UndecodableDescenders (NonEmptyArray.singleton failure))
  )

-- | The mismatch the lines name; a test that names none expects a font.
mismatched ∷ Array String → Outcome
mismatched lines =
  maybe (Right "no mismatch") mismatchOf (NonEmptyArray.fromArray lines)
  where
  mismatchOf every = Left
    (inj (Proxy ∷ Proxy "unusableDescenders") (MismatchedDescenders every))
