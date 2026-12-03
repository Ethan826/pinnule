-- | The command line through `Program.Command.run` with in-memory
-- | capabilities (T04 ruling 6): what it prints, what it writes, and its
-- | exit status, for each command and each kind of failure.
module Test.Program.Command (commandSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Map as Map
import Data.Tuple (Tuple(..), fst)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Program.Command (Capabilities, Outcome)
import Test.AnalysisJson
  ( loveConquersAllJson
  , loveConquersJson
  , loveConquersWith
  , twoAlternativesJson
  , twoAlternativesOf
  )
import Test.Program.Expected
  ( expectedDocuments
  , expectedLoveConquers
  , usageLine
  )
import Test.Program.FontFile (fontFileSpec)
import Test.Program.FormatVersion (formatVersionSpec)
import Test.Program.Memory (Disk, Memory, memoryCapabilities)
import Test.Program.Running (runOnDisk)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

commandSpec ∷ Spec Unit
commandSpec = describe "Program.Command, the command line" do
  fontFileSpec
  formatVersionSpec
  it "renders one alternative to stdout, exactly" do
    disk ← diskWith [ Tuple "love.json" loveConquersJson ]
    svg ← expectedLoveConquers
    outcomeOf disk [ "render", "love.json" ]
      `shouldEqual` { stdout: svg, stderr: "", exit: 0 }
  it "refuses several alternatives without --out-dir, writing nothing" do
    disk ← diskWith [ Tuple "two.json" twoAlternativesJson ]
    run' disk [ "render", "two.json" ] `shouldEqual` Tuple
      { stdout: ""
      , stderr: "2 alternatives need --out-dir\n" <> usageLine
      , exit: 2
      }
      disk
  it "writes each alternative to its numbered file in --out-dir" do
    disk ← diskWith [ Tuple "all.json" loveConquersAllJson ]
    expected ← expectedDocuments loveConquersAllJson
    let
      Tuple outcome written =
        run' disk [ "render", "all.json", "--out-dir", "out" ]
    -- The two analyses draw differently, so a swapped or repeated
    -- document fails below.
    Array.length expected `shouldEqual` 2
    (Array.index expected 0 /= Array.index expected 1) `shouldEqual` true
    outcome `shouldEqual` { stdout: "", stderr: "", exit: 0 }
    Map.lookup "out/1.svg" written `shouldEqual` Array.index expected 0
    Map.lookup "out/2.svg" written `shouldEqual` Array.index expected 1
  it "takes the font by id" do
    disk ← diskWith [ Tuple "love.json" loveConquersJson ]
    svg ← expectedLoveConquers
    outcomeOf disk [ "render", "--font", "eb-garamond", "love.json" ]
      `shouldEqual` { stdout: svg, stderr: "", exit: 0 }
  it "checks a valid analysis, printing nothing" do
    disk ← diskWith [ Tuple "love.json" loveConquersJson ]
    outcomeOf disk [ "check", "love.json" ]
      `shouldEqual` { stdout: "", stderr: "", exit: 0 }
  it "reports every decoding failure of an invalid analysis, one a line" do
    disk ← diskWith [ Tuple "bad.json" (loveConquersWith threeFailures) ]
    outcomeOf disk [ "check", "bad.json" ] `shouldEqual`
      { stdout: ""
      , stderr: "sentence: expected a string, found 5\n"
          <> "alternatives[0].subject.head: expected one key: \"noun\" or "
          <> "\"pronoun\", found the key \"verb\"\n"
          <> "alternatives[0].predicate.directObject: expected an object or "
          <> "null, found \"x\"\n"
      , exit: 1
      }
  it "reports every validation failure, one a line" do
    disk ← diskWith [ Tuple "bad.json" (loveConquersWith wrongSentence) ]
    outcomeOf disk [ "check", "bad.json" ] `shouldEqual`
      { stdout: ""
      , stderr: "alternatives[0]: missing from the tree \"Hate\"; "
          <> "not in the sentence \"Love\"\n"
      , exit: 1
      }
  it "reports a word the font cannot measure" do
    disk ← diskWith [ Tuple "zh.json" (loveConquersWith chinese) ]
    outcomeOf disk [ "render", "zh.json" ] `shouldEqual`
      { stdout: ""
      , stderr: "alternatives[0]: eb-garamond has no \"中\" (U+4E2D), "
          <> "in \"中\"\n"
      , exit: 1
      }
  it "refuses an unknown command, flag or font, and a missing file" do
    disk ← diskWith [ Tuple "love.json" loveConquersJson ]
    outcomeOf disk [ "draw", "love.json" ]
      `shouldEqual` usage "unknown command \"draw\""
    outcomeOf disk [ "render", "love.json", "--colour", "red" ]
      `shouldEqual` usage "unknown flag \"--colour\""
    outcomeOf disk [ "check", "love.json", "--font", "eb-garamond" ]
      `shouldEqual` usage "unknown flag \"--font\""
    outcomeOf disk [ "render", "love.json", "--font", "comic" ]
      `shouldEqual` refusedWith "unknown font \"comic\"\n"
    outcomeOf disk [ "render", "love.json", "--font", "../eb-garamond" ]
      `shouldEqual` refusedWith "unknown font \"../eb-garamond\"\n"
    outcomeOf disk [ "check", "gone.json" ] `shouldEqual` refusedWith
      ( "cannot read \"gone.json\": ENOENT: no such file or directory,"
          <> " open 'gone.json'\n"
      )
  it "keeps a missing file whose name holds a newline on one line" do
    disk ← diskWith []
    outcomeOf disk [ "check", "gone\n.json" ] `shouldEqual` refusedWith
      ( "cannot read \"gone\\n.json\": ENOENT: no such file or directory,"
          <> " open 'gone\\n.json'\n"
      )
  it "escapes every control character and line separator it prints" do
    -- ESC, NEL (U+0085) and LINE SEPARATOR (U+2028); `show` leaves the
    -- last two as they are, so the line itself must escape them.
    disk ← diskWith []
    outcomeOf disk [ "check", "a\x00001B_\x000085_\x002028_z" ]
      `shouldEqual` refusedWith
        ( "cannot read \"a\\27_\\u0085_\\u2028_z\": ENOENT: no such file or"
            <> " directory, open 'a\\u001B_\\u0085_\\u2028_z'\n"
        )
  it "keeps each failed write on one line" do
    disk ← diskWith [ Tuple "all.json" loveConquersAllJson ]
    outcomeWith refusingWrites disk
      [ "render", "all.json", "--out-dir", "o\nut" ]
      `shouldEqual` refusedWith
        ( "cannot write \"o\\nut/1.svg\": EACCES: permission denied,"
            <> " open 'o\\nut/1.svg'\n"
            <> "cannot write \"o\\nut/2.svg\": EACCES: permission denied,"
            <> " open 'o\\nut/2.svg'\n"
        )
  it "decides the alternatives' count before measuring them" do
    -- EB Garamond has no "中", but two alternatives without --out-dir are
    -- a usage error, found before anything is measured.
    disk ← diskWith [ Tuple "two.json" (twoAlternativesOf "中") ]
    run' disk [ "render", "two.json" ] `shouldEqual` Tuple
      { stdout: ""
      , stderr: "2 alternatives need --out-dir\n" <> usageLine
      , exit: 2
      }
      disk
  it "prints one alternative even with --out-dir, writing no file" do
    disk ← diskWith [ Tuple "love.json" loveConquersJson ]
    svg ← expectedLoveConquers
    run' disk [ "render", "love.json", "--out-dir", "out" ]
      `shouldEqual` Tuple { stdout: svg, stderr: "", exit: 0 } disk
  it "keeps a failure at a key holding a newline on one line" do
    disk ← diskWith [ Tuple "bad.json" (loveConquersWith newlineKey) ]
    outcomeOf disk [ "check", "bad.json" ] `shouldEqual`
      { stdout: ""
      , stderr: "[\"a\\nb\"]: expected no such field, found 1\n"
      , exit: 1
      }
  it "takes a font by any single directory name under the fonts root" do
    disk ← diskWithFont "book_serif" [ Tuple "love.json" loveConquersJson ]
    svg ← expectedLoveConquers
    outcomeOf disk [ "render", "--font", "book_serif", "love.json" ]
      `shouldEqual` { stdout: svg, stderr: "", exit: 0 }
  it "refuses a font id that is not one directory name under the root" do
    -- Each id would reach a metrics file on this disk if it were joined
    -- to the fonts root unchecked.
    disk ← diskWithMetricsAt escapes [ Tuple "love.json" loveConquersJson ]
    for_ outsideIds \font →
      outcomeOf disk [ "render", "love.json", "--font", font ]
        `shouldEqual` refusedWith ("unknown font " <> show font <> "\n")
  it "refuses missing and surplus arguments" do
    disk ← diskWith []
    outcomeOf disk [] `shouldEqual` usage "missing command"
    outcomeOf disk [ "check" ]
      `shouldEqual` usage "missing argument <analysis.json>"
    outcomeOf disk [ "check", "a.json", "b.json" ]
      `shouldEqual` usage "unexpected argument \"b.json\""
    outcomeOf disk [ "render", "a.json", "--font" ]
      `shouldEqual` usage "missing value for --font"
    outcomeOf disk [ "render", "a.json", "--out-dir", "o", "--out-dir", "p" ]
      `shouldEqual` usage "--out-dir given twice"
  where
  threeFailures parts = parts
    { sentence = "5"
    , subject = verbHead
    , object = ", \"directObject\": \"x\""
    }
  verbHead = """{ "head": { "verb": "Love" } }"""
  wrongSentence parts = parts { sentence = "\"Hate conquers.\"" }
  chinese parts = parts
    { sentence = "\"中 conquers.\""
    , subject = """{ "head": { "noun": "中" } }"""
    }
  usage problem =
    { stdout: "", stderr: problem <> "\n" <> usageLine, exit: 2 }
  refusedWith message = { stdout: "", stderr: message, exit: 2 }
  newlineKey parts =
    parts { sentence = "\"Love conquers.\", \"a\\nb\": 1" }
  nul = "\x0"
  outsideIds =
    [ "", ".", "..", "../eb-garamond", "eb-garamond/.", "a" <> nul <> "b" ]
      <> [ "..\\eb-garamond" ]
  escapes =
    [ "fonts/metrics.json"
    , "metrics.json"
    , "eb-garamond/metrics.json"
    , "fonts/eb-garamond/metrics.json"
    , "fonts/a" <> nul <> "b/metrics.json"
    , "fonts/..\\eb-garamond/metrics.json"
    ]

-- | A disk holding the files and the committed EB Garamond metrics.
diskWith ∷ Array (Tuple String String) → Aff Disk
diskWith files = diskWithFont "eb-garamond" files

-- | A disk holding the files and EB Garamond's metrics under the id.
diskWithFont ∷ String → Array (Tuple String String) → Aff Disk
diskWithFont font = diskWithMetricsAt [ "fonts/" <> font <> "/metrics.json" ]

-- | A disk holding the files and EB Garamond's metrics at each path.
diskWithMetricsAt ∷ Array String → Array (Tuple String String) → Aff Disk
diskWithMetricsAt paths files = do
  metrics ← liftEffect
    (readTextFile UTF8 "assets/fonts/eb-garamond/metrics.json")
  pure (Map.fromFoldable (files <> map (flip Tuple metrics) paths))

run' ∷ Disk → Array String → Tuple Outcome Disk
run' disk arguments = runOnDisk memoryCapabilities disk arguments

outcomeOf ∷ Disk → Array String → Outcome
outcomeOf disk arguments = outcomeWith memoryCapabilities disk arguments

outcomeWith ∷ Capabilities Memory → Disk → Array String → Outcome
outcomeWith capabilities disk arguments =
  fst (runOnDisk capabilities disk arguments)

-- | The disk, but every write refused with Node's message, which holds the
-- | path as it is.
refusingWrites ∷ Capabilities Memory
refusingWrites = memoryCapabilities { writeFile = refused }
  where
  refused path _ =
    pure (Left ("EACCES: permission denied, open '" <> path <> "'"))
