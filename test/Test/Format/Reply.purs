-- | Reading the analysis out of a model's reply (P2-T08 ruling 1): which
-- | fenced block is the analysis, and the outcome of reading it.
module Test.Format.Reply (replySpec) where

import Prelude

import Data.Argonaut.Parser (jsonParser)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Data.Traversable (traverse)
import Data.Variant (inj)
import Format.Reply (ReplyOutcome(..), analysisBlock, readReply)
import Effect (Effect)
import Effect.Class (liftEffect)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

-- | How many times `JSON.parse` ran while the outcome was computed.
foreign import parsesDuring ∷ (Unit → ReplyOutcome) → Effect Int

-- | A reply's lines joined by line feeds.
reply ∷ Array String → String
reply = joinWith "\n"

-- | A valid analysis, written on one line.
valid ∷ String
valid = "{ \"format\": 2, \"sentence\": \"Love conquers.\", "
  <> "\"alternatives\": [{ \"subject\": { \"head\": { \"noun\": \"Love\" } }, "
  <> "\"predicate\": { \"verb\": { \"words\": [\"conquers\"] } } }] }"

-- | JSON cut off after a key.
unfinished ∷ String
unfinished = "{ \"format\": "

-- | Another valid analysis, of a different sentence.
other ∷ String
other = "{ \"format\": 2, \"sentence\": \"She sings.\", "
  <>
    "\"alternatives\": [{ \"subject\": { \"head\": { \"pronoun\": \"She\" } }, "
  <> "\"predicate\": { \"verb\": { \"words\": [\"sings\"] } } }] }"

replySpec ∷ Spec Unit
replySpec = describe "Format.Reply" do
  fencesSpec
  outcomesSpec

fencesSpec ∷ Spec Unit
fencesSpec = describe "the analysis block" do
  it "reads a json block between prose" $ deferred \_ →
    analysisBlock (reply [ "Here:", "```json", valid, "```", "Done." ])
      `shouldEqual` Just valid
  it "reads the last of two json blocks" $ deferred \_ →
    analysisBlock
      (reply [ "```json", valid, "```", "or", "```json", other, "```" ])
      `shouldEqual` Just other
  it "takes a json line inside a text block as content" $ deferred \_ →
    analysisBlock
      ( reply
          [ "```json"
          , valid
          , "```"
          , "```text"
          , "```json"
          , other
          , "```"
          , "after"
          ]
      )
      `shouldEqual` Just valid
  it "reads an unclosed last json block to the end, after a closed one"
    $ deferred \_ →
        analysisBlock
          (reply [ "```json", valid, "```", "```json", other, "trailing" ])
          `shouldEqual` Just (reply [ other, "trailing" ])
  it "closes on a last line without a line ending" $ deferred \_ →
    analysisBlock (reply [ "```json", valid, "```" ]) `shouldEqual` Just valid
  it "closes on a fence followed by spaces and tabs" $ deferred \_ →
    analysisBlock (reply [ "```json", valid, "``` \t", "```text", "x" ])
      `shouldEqual` Just valid
  it "does not take JSON, jsonc, a backtick or no info string" $ deferred \_ →
    map analysisBlock
      [ reply [ "```JSON", valid, "```" ]
      , reply [ "```jsonc", valid, "```" ]
      , reply [ "```json`", valid, "```" ]
      , reply [ "```", valid, "```" ]
      ]
      `shouldEqual` [ Nothing, Nothing, Nothing, Nothing ]
  it "takes four backticks or three tildes as ordinary lines" $ deferred \_ →
    map analysisBlock
      [ reply [ "````", "```json", valid, "```" ]
      , reply [ "~~~", "```json", valid, "```" ]
      ]
      `shouldEqual` [ Just valid, Just valid ]
  it "takes a line of four backticks as no opening fence" $ deferred \_ →
    analysisBlock (reply [ "````json", valid, "````" ]) `shouldEqual` Nothing
  it "trims spaces and tabs around the info string" $ deferred \_ →
    analysisBlock (reply [ "```\tjson  ", valid, "```" ])
      `shouldEqual` Just valid
  it "reads carriage return and line feed as a line ending" $ deferred \_ →
    analysisBlock (joinWith "\r\n" [ "Here:", "```json", valid, "```", "" ])
      `shouldEqual` Just valid

outcomesSpec ∷ Spec Unit
outcomesSpec = describe "the outcome" do
  it "finds no JSON in a reply without a json block" $ deferred \_ →
    readReply (reply [ "I cannot encode this.", "```text", valid, "```" ])
      `shouldEqual` NoJsonFound
  it "keeps the parser's message for content that is not JSON"
    $ deferred \_ →
        readReply (reply [ "```json", unfinished, "```" ])
          `shouldEqual` either NotJson (const NoJsonFound)
            (jsonParser unfinished)
  it "takes a malformed later block though an earlier one is valid"
    $ deferred \_ →
        isNotJson
          (readReply (reply [ "```json", valid, "```", "```json", "{", "```" ]))
          `shouldEqual` true
  it "decodes a valid block" $ deferred \_ →
    Right (readReply (reply [ "```json", valid, "```" ]))
      `shouldEqual` map Analyzed (decodedAnalysis valid)
  it "refuses format 1 as retired and format 7 as unknown" $ deferred \_ →
    map (readReply <<< inBlock) [ "{ \"format\": 1 }", "{ \"format\": 7 }" ]
      `shouldEqual`
        [ DoesNotDecode (inj (Proxy ∷ Proxy "retiredFormat") unit)
        , DoesNotDecode (inj (Proxy ∷ Proxy "unknownFormat") "7")
        ]
  it "keeps both failures of a document with two" $ deferred \_ →
    readReply (inBlock twoFailures) `shouldEqual` DoesNotDecode
      ( inj (Proxy ∷ Proxy "undecodableAnalysis")
          ( NonEmptyArray.cons'
              { path: "sentence", expected: "a string", found: "3" }
              [ { path: "alternatives"
                , expected: "at least one alternative"
                , found: "nothing"
                }
              ]
          )
      )
  it "parses a block once, and decodes only what parsed" do
    counts ← liftEffect
      ( traverse (parsesDuring <<< reading)
          [ inBlock unfinished, inBlock valid ]
      )
    counts `shouldEqual` [ 1, 1 ]
  where
  reading text _ = readReply text
  inBlock content = reply [ "```json", content, "```" ]
  twoFailures = "{ \"format\": 2, \"sentence\": 3 }"
  isNotJson outcome = case outcome of
    NotJson _ → true
    _ → false
