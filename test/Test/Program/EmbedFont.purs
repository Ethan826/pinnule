-- | `pinnule render --embed-font` through `Program.Command.run` with
-- | in-memory files (P2-T04c rulings 1 and 2): the drawing holds one
-- | `@font-face` whose data is the font entry's `embed.woff`, under the
-- | family the drawing names; a word holding a code point outside
-- | `embed.json`'s set is refused, exit 1, naming the word and the code
-- | point; without the switch the output and the outcome are as before.
module Test.Program.EmbedFont (embedFontSpec) where

import Prelude

import Data.Foldable (foldl)
import Data.Map as Map
import Data.String (Pattern(..), Replacement(..), replace)
import Data.Tuple (Tuple(..), fst)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Program.Command (Outcome)
import Test.AnalysisJson (loveConquersJson, loveConquersWith, nounPhrase)
import Test.FontDisk (garamondFiles)
import Test.Program.Expected (expectedLoveConquers, usageLine)
import Test.Program.Memory (Disk, memoryCapabilities)
import Test.Program.Running (runOnDisk)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

embedFontSpec ∷ Spec Unit
embedFontSpec = describe "render --embed-font" do
  it "writes the font face from embed.woff after the svg start, exactly" do
    disk ← diskWithEmbedding
    svg ← expectedLoveConquers
    outcomeOf disk [ "render", "love.json", "--embed-font" ]
      `shouldEqual` { stdout: withFace svg, stderr: "", exit: 0 }
  it "takes the switch with no value, before the file" do
    disk ← diskWithEmbedding
    svg ← expectedLoveConquers
    outcomeOf disk [ "render", "--embed-font", "love.json" ]
      `shouldEqual` { stdout: withFace svg, stderr: "", exit: 0 }
  it "writes exactly what it wrote before without the switch" do
    disk ← diskWithEmbedding
    svg ← expectedLoveConquers
    outcomeOf disk [ "render", "love.json" ]
      `shouldEqual` { stdout: svg, stderr: "", exit: 0 }
  it "draws words whose code points the embedded font covers" do
    disk ← diskWithEmbedding
    map (exitFor disk [ "--embed-font" ]) [ "naïve", "Æsop" ]
      `shouldEqual` [ 0, 0 ]
  it "refuses a word holding a code point outside the set, exit 1" do
    disk ← diskWithEmbedding
    outcomeOf (wordOn disk "Đorđe") [ "render", "w.json", "--embed-font" ]
      `shouldEqual`
        { stdout: ""
        , stderr: "alternatives[0]: \"Đorđe\" holds U+0110, which the"
            <> " embedded font does not cover\n"
        , exit: 1
        }
  it "draws that word without the switch" do
    disk ← diskWithEmbedding
    exitFor disk [] "Đorđe" `shouldEqual` 0
  it "refuses a word the metrics lack too as uncovered, with the switch" do
    disk ← diskWithEmbedding
    outcomeOf (wordOn disk "日本") [ "render", "w.json", "--embed-font" ]
      `shouldEqual`
        { stdout: ""
        , stderr: "alternatives[0]: \"日本\" holds U+65E5, which the"
            <> " embedded font does not cover\n"
        , exit: 1
        }
  it "refuses an uncovered conjunction as uncovered, with it" do
    disk ← joinerOn <$> diskWithEmbedding <*> joinedWith writtenJoiner
    outcomeOf disk [ "render", "u.json", "--embed-font" ]
      `shouldEqual`
        { stdout: ""
        , stderr: "alternatives[0]: \"日本\" holds U+65E5, which the"
            <> " embedded font does not cover\n"
        , exit: 1
        }
  it "draws an understood joiner it cannot cover as x, with it" do
    disk ← joinerOn <$> diskWithEmbedding <*> joinedWith understoodJoiner
    (outcomeOf disk [ "render", "u.json", "--embed-font" ]).exit
      `shouldEqual` 0
  it "refuses that word as unmeasurable without the switch" do
    disk ← diskWithEmbedding
    outcomeOf (wordOn disk "日本") [ "render", "w.json" ]
      `shouldEqual`
        { stdout: ""
        , stderr: "alternatives[0]: eb-garamond has no \"日\" (U+65E5), in"
            <> " \"日本\"\n"
        , exit: 1
        }
  it "refuses a font entry missing embed.json or embed.woff, exit 2" do
    disk ← diskWithEmbedding
    outcomeOf (Map.delete woffPath disk) embedding `shouldEqual`
      refusedWith (missing woffPath)
    outcomeOf (Map.delete descriptionPath disk) embedding `shouldEqual`
      refusedWith (missing descriptionPath)
  it "refuses a malformed embed.json, exit 2, naming the font and file" do
    disk ← diskWithEmbedding
    outcomeOf (Map.insert descriptionPath "{ \"extra\": 1 }" disk) embedding
      `shouldEqual` refusedWith
        ( "font eb-garamond: embed.json: builtFrom: expected an object,"
            <> " found nothing\n"
            <> "font eb-garamond: embed.json: codePoints: expected an array"
            <> " of code points, found nothing\n"
            <> "font eb-garamond: embed.json: file: expected a string,"
            <> " found nothing\n"
            <> "font eb-garamond: embed.json: sha256: expected a string,"
            <> " found nothing\n"
            <> "font eb-garamond: embed.json: extra: expected no such field,"
            <> " found 1\n"
        )
  it "refuses the switch with a value, given twice, or with check" do
    disk ← diskWithEmbedding
    outcomeOf disk [ "render", "love.json", "--embed-font", "yes" ]
      `shouldEqual` usage "unexpected argument \"yes\""
    outcomeOf disk [ "render", "love.json", "--embed-font", "--embed-font" ]
      `shouldEqual` usage "--embed-font given twice"
    outcomeOf disk [ "check", "love.json", "--embed-font" ]
      `shouldEqual` usage "unknown flag \"--embed-font\""
  where
  embedding = [ "render", "love.json", "--embed-font" ]
  usage problem =
    { stdout: "", stderr: problem <> "\n" <> usageLine, exit: 2 }
  refusedWith message = { stdout: "", stderr: message, exit: 2 }
  missing path = "font eb-garamond: cannot read " <> show path
    <> ": ENOENT: no such file or directory, open '"
    <> path
    <> "'\n"

woffPath ∷ String
woffPath = "fonts/eb-garamond/embed.woff"

descriptionPath ∷ String
descriptionPath = "fonts/eb-garamond/embed.json"

-- | The analysis, EB Garamond's committed metrics and embed.json, and
-- | "foo" as its WOFF, which is "Zm9v" in base64.
diskWithEmbedding ∷ Aff Disk
diskWithEmbedding = do
  font ← garamondFiles "eb-garamond"
  description ← committed "embed.json"
  pure
    ( Map.fromFoldable
        ( font <>
            [ Tuple "love.json" loveConquersJson
            , Tuple descriptionPath description
            , Tuple woffPath "foo"
            ]
        )
    )
  where
  committed name =
    liftEffect (readTextFile UTF8 ("assets/fonts/eb-garamond/" <> name))

-- | The document with the face EB Garamond's entry gives it, at wght 400.
withFace ∷ String → String
withFace svg = replace (Pattern ">\n") (Replacement (">\n" <> face)) svg
  where
  face = "<style>@font-face { font-family: \"EB Garamond\"; font-weight: 400;"
    <> " src: url(\"data:font/woff;base64,Zm9v\") format(\"woff\"); }"
    <> "</style>\n"

-- | The disk with `w.json`: "<word> conquers.", the word its subject.
wordOn ∷ Disk → String → Disk
wordOn disk word = Map.insert "w.json" (loveConquersWith withWord) disk
  where
  withWord parts = parts
    { sentence = "\"" <> word <> " conquers.\""
    , subject = nounPhrase word "noun" []
    }

-- | The gallery's joined modifiers with each text given in place of one
-- | of theirs.
joinedWith ∷ Array (Tuple Pattern String) → Aff String
joinedWith edits = liftEffect do
  text ← readTextFile UTF8 "docs/gallery/coordinated-adjectives.json"
  pure (foldl edited text edits)
  where
  edited text (Tuple pattern replacement) =
    replace pattern (Replacement replacement) text

-- | "日本" written as the conjunction of the second gap, in the sentence
-- | as in the tree, drawn in full.
writtenJoiner ∷ Array (Tuple Pattern String)
writtenJoiner =
  [ Tuple (Pattern "{ \"conjunction\": \"and\" }")
      "{ \"conjunction\": \"日本\" }"
  , Tuple (Pattern "moral, and muscular") "moral, 日本 muscular"
  ]

-- | "日本" as the understood conjunction of the first gap, drawn as x.
understoodJoiner ∷ Array (Tuple Pattern String)
understoodJoiner =
  [ Tuple (Pattern "{ \"understood\": \"and\" }")
      "{ \"understood\": \"日本\" }"
  ]

-- | The disk with `u.json` holding the analysis.
joinerOn ∷ Disk → String → Disk
joinerOn disk analysis = Map.insert "u.json" analysis disk

exitFor ∷ Disk → Array String → String → Int
exitFor disk switches word =
  (outcomeOf (wordOn disk word) ([ "render", "w.json" ] <> switches)).exit

outcomeOf ∷ Disk → Array String → Outcome
outcomeOf disk arguments =
  fst (runOnDisk memoryCapabilities disk arguments)
