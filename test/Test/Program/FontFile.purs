-- | The configured font's file through `pinnule render` (T04 round 3): a
-- | drawing asks for the instance the font was measured at (F10), even a
-- | fractional one (round 4, F13), and a table the font gate refuses is a
-- | broken font, exit 2, not an analysis that cannot be drawn (F11). A
-- | metrics file that is there but cannot be read is reported with its
-- | path and error, not as an unknown font (round 4, F16).
module Test.Program.FontFile (fontFileSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Map as Map
import Data.Maybe (Maybe(..))
import Data.String
  ( Pattern(..)
  , Replacement(..)
  , joinWith
  , length
  , replace
  , split
  , take
  )
import Data.Tuple (Tuple(..), fst)
import Effect.Aff (Aff)
import Program.Command (Capabilities, Outcome)
import Runtime.Files (ReadFailure(..))
import Test.AnalysisJson (loveConquersJson)
import Test.Deferred (deferred)
import Test.FontDisk (garamondTexts)
import Test.Program.Expected (expectedLoveConquers)
import Test.Program.Memory (Disk, Memory, memoryCapabilities)
import Test.Program.ProductionGeometry (productionGeometrySpec)
import Test.Program.Running (runOnDisk)
import Test.Spec (Spec, it)
import Test.Spec.Assertions (shouldEqual)

fontFileSpec ∷ Spec Unit
fontFileSpec = do
  productionGeometrySpec
  it "asks for the weight the font was measured at: 400, exactly" do
    disk ← diskWithInstance "{\"wght\":400}"
    firstText (outcomeOf disk).stdout `shouldEqual` Just (loveText "400")
  it "asks for a weight of 700 from a font measured at 700, exactly" do
    disk ← diskWithInstance "{\"wght\":700}"
    firstText (outcomeOf disk).stdout `shouldEqual` Just (loveText "700")
  it "asks for a fractional weight of 425.5 as written, exactly" do
    -- Before the fix render refused the weight, exit 2.
    disk ← diskWithInstance "{\"wght\":425.5}"
    firstText (outcomeOf disk).stdout `shouldEqual` Just (loveText "425.5")
  it "asks for a fractional opsz of 10.5 as written, exactly" do
    -- Before the fix render refused the coordinate, exit 2.
    disk ← diskWithInstance "{\"opsz\":10.5,\"wght\":400}"
    firstText (outcomeOf disk).stdout `shouldEqual` Just
      ( loveTextWith "400"
          "; font-variation-settings: &quot;opsz&quot; 10.5"
      )
  it "expects Love conquers at the coordinates worked by hand" do
    -- "Love" advances 30512 and "conquers" 56416. Half of the tall
    -- letter is 704 × 16 / 2 = 5632, greater than the divider edge
    -- plus 1/16 em. Each stretch adds 11264 to its advance, so the
    -- divider is at 41776 and the baseline ends at 109456.
    svg ← expectedLoveConquers
    placedLines svg `shouldEqual`
      [ "<line x1=\"0.000\" y1=\"0.000\" x2=\"109.456\" y2=\"0.000\""
      , "<text x=\"5.632\" y=\"-2.250\""
      , "<line x1=\"41.776\" y1=\"-8.072\" x2=\"41.776\" y2=\"8.072\""
      , "<text x=\"47.408\" y=\"-2.250\""
      ]
  it "refuses a font with an ascender of zero as broken, exit 2"
    $ deferred \_ → do
        -- Before the fix this font decoded, and render exited 1 for the
        -- analysis.
        outcomeOf (diskWithTable (brokenTable "0" """{ "76": 584 }"""))
          `shouldEqual` refusedWith
            ( "font eb-garamond: metrics.json: ascender: expected a whole"
                <> " number of one or more, found 0\n"
            )
  it "refuses a font with no advances as broken, exit 2" $ deferred \_ → do
    -- Before the fix render exited 1, blaming the analysis for a glyph.
    outcomeOf (diskWithTable (brokenTable "1007" "{}"))
      `shouldEqual` refusedWith
        ( "font eb-garamond: metrics.json: advances: expected an object of"
            <> " one advance or more, found an empty object\n"
        )
  it "reports an unreadable font's metrics path and read error, exit 2"
    (deferred reportsUnreadable)
  it "refuses a font with no descenders file, naming its path, exit 2"
    $ deferred \_ →
        -- P2-T04d ruling 2: never a font treated as having no descenders.
        outcomeOf (withoutDescenders unit) `shouldEqual` refusedWith
          ( "font eb-garamond: cannot read \"" <> descendersPath
              <> "\": ENOENT: no such file or directory, open '"
              <> descendersPath
              <> "'\n"
          )
  it "refuses descenders that are not JSON, naming their path, exit 2"
    $ deferred \_ →
        outcomeOf (diskWithTables (brokenTable "1007" fine) "{")
          `shouldEqual` refusedWith
            ( "font eb-garamond: " <> descendersPath
                <> ": document: expected JSON, found Expected property"
                <> " name or '}' in JSON at position 1 (line 1 column 2)\n"
            )
  it "refuses descenders of another font, naming their path, exit 2"
    $ deferred \_ →
        outcomeOf (diskWithTables (brokenTable "1007" fine) (otherFont unit))
          `shouldEqual` refusedWith
            ( "font eb-garamond: " <> descendersPath
                <> ": builtFrom.font is \"g\", but metrics.json's is \"f\"\n"
            )
  it "still calls a font with no metrics file unknown, exit 2" $ deferred \_ →
    outcomeWith refusingMetrics (Map.singleton "love.json" loveConquersJson)
      `shouldEqual` refusedWith "unknown font \"eb-garamond\"\n"
  where
  -- Before the fix this said unknown font "eb-garamond".
  reportsUnreadable _ =
    outcomeWith refusingMetrics (diskWithTable "{}") `shouldEqual` refusedWith
      ( "font eb-garamond: cannot read \"" <> metricsPath <> "\": EACCES:"
          <> " permission denied, open '"
          <> metricsPath
          <> "'\n"
      )
  refusedWith message = { stdout: "", stderr: message, exit: 2 }
  fine = """{ "76": 584 }"""
  withoutDescenders _ = Map.delete descendersPath
    (diskWithTable (brokenTable "1007" fine))
  otherFont _ = replace (Pattern "\"f\"") (Replacement "\"g\"")
    brokenDescenders

descendersPath ∷ String
descendersPath = "fonts/eb-garamond/descenders.json"

-- | `pinnule render love.json` on the disk.
outcomeOf ∷ Disk → Outcome
outcomeOf disk = outcomeWith memoryCapabilities disk

outcomeWith ∷ Capabilities Memory → Disk → Outcome
outcomeWith capabilities disk =
  fst (runOnDisk capabilities disk [ "render", "love.json" ])

metricsPath ∷ String
metricsPath = "fonts/eb-garamond/metrics.json"

-- | The disk, but a metrics file that is there cannot be read.
refusingMetrics ∷ Capabilities Memory
refusingMetrics = memoryCapabilities { readFile = readOrRefuse }
  where
  readOrRefuse path = memoryCapabilities.readFile path >>= refusedAt path
  refusedAt path read
    | path == metricsPath = pure (deniedIfThere path read)
    | otherwise = pure read

-- | The read refused with Node's message for a file it may not open, if
-- | the file is there; still missing if not.
deniedIfThere
  ∷ String → Either ReadFailure String → Either ReadFailure String
deniedIfThere path read = read >>= const (Left (Unreadable denied))
  where
  denied = "EACCES: permission denied, open '" <> path <> "'"

-- | "Love conquers." and EB Garamond's metrics, but built from the given
-- | instance: the committed advances stand in for that instance's.
diskWithInstance ∷ String → Aff Disk
diskWithInstance axes = do
  texts ← garamondTexts
  pure
    ( diskWithTables (rebuilt texts.metrics)
        (rebuiltDescenders texts.descenders)
    )
  where
  rebuilt = replace (Pattern "\"instance\":{\"wght\":400}")
    (Replacement ("\"instance\":" <> axes))
  rebuiltDescenders = replace
    (Pattern "\"instance\": {\n   \"wght\": 400\n  }")
    (Replacement ("\"instance\": " <> axes))

-- | A disk holding "Love conquers.", the metrics table, and descenders
-- | that match a table built as `brokenTable` builds one.
diskWithTable ∷ String → Disk
diskWithTable table = diskWithTables table brokenDescenders

-- | A disk holding "Love conquers." and the two tables.
diskWithTables ∷ String → String → Disk
diskWithTables table descenders = Map.fromFoldable
  [ Tuple "love.json" loveConquersJson
  , Tuple "fonts/eb-garamond/metrics.json" table
  , Tuple "fonts/eb-garamond/descenders.json" descenders
  ]

-- | Descenders matching `brokenTable`'s id, units, font and instance.
brokenDescenders ∷ String
brokenDescenders =
  """{ "builtFrom": { "font": "f", "instance": { "wght": 400 } },"""
    <> """ "descenders": [], "id": "eb-garamond", "unitsPerEm": 1000 }"""

-- | A metrics table with the given ascender and advances, otherwise well
-- | formed.
brokenTable ∷ String → String → String
brokenTable ascender advances =
  """{ "family": "EB Garamond", "id": "eb-garamond", "unitsPerEm": 1000,"""
    <> """ "ascender": """
    <> ascender
    <> """, "descender": 298, "tallLetter": 704, "advances": """
    <> advances
    <> """, "builtFrom": { "font": "f", "instance": { "wght": 400 },"""
    <> """ "licenseFile": "l" } }"""

-- | The first `<text>` element of a document.
firstText ∷ String → Maybe String
firstText document =
  Array.find (startsWith "<text") (split (Pattern "\n") document)

-- | Each line and text element's opening up to its coordinates, in
-- | order.
placedLines ∷ String → Array String
placedLines document = map coordinatesOf
  (Array.filter placed (split (Pattern "\n") document))
  where
  placed line = startsWith "<text" line || startsWith "<line" line
  coordinatesOf line = joinWith " "
    (Array.takeWhile hasCoordinate (split (Pattern " ") line))
  hasCoordinate word = startsWith "<" word || startsWith "x" word
    || startsWith "y" word

startsWith ∷ String → String → Boolean
startsWith start line = take (length start) line == start

-- | "Love", the first label of "Love conquers.", at the weight: it starts
-- | half a tall letter (5632) along the baseline, and sits the text gap
-- | (150 / 2 + 1600 / 16 = 175, T04b ruling 1) above it.
loveText ∷ String → String
loveText weight = loveTextWith weight ""

-- | "Love" at the weight, with the variation settings written after the
-- | rest of its inline style.
loveTextWith ∷ String → String → String
loveTextWith weight variations = "<text x=\"5.632\" y=\"-2.250\""
  <> " font-family=\"&quot;EB Garamond&quot;, &quot;Iowan Old Style&quot;,"
  <> " &quot;Palatino Linotype&quot;, Palatino, &quot;Book Antiqua&quot;,"
  <> " Georgia, serif\" font-size=\"16.000\" font-weight=\""
  <> weight
  <> "\" style=\"font-kerning: none; font-variant-ligatures: none;"
  <> " font-feature-settings: &quot;kern&quot; 0, &quot;liga&quot; 0,"
  <> " &quot;clig&quot; 0; font-optical-sizing: none"
  <> variations
  <> "\">Love</text>"
