-- | The drawings of P3-T02b's corpus rows (D08 to D11, D15, D16, DS03 to
-- | DS07) in both metrics, written with their SHA-256 hashes, so a later
-- | tranche can show that none of them changed (P3-T02c's compatibility
-- | row). In EB Garamond each is drawn as `pinnule render` draws it; with
-- | the fixed metric, at the production size with the fixtures' quarter-em
-- | gaps. The drawings go to
-- | `.build/corpus/hashed/<metric>/<ID>.svg` and the hashes, one line
-- | each as `<metric> <ID> <hash>`, to `.build/corpus/hashed/hashes.txt`,
-- | and the hashes must match the pinned drawings for each row.
module Test.CorpusHashes
  ( corpusHashesSpec
  , fixedOf
  , garamondOf
  , sha256Hex
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Data.Traversable (for)
import Data.Variant (Variant)
import Domain.FontInstance (defaultInstance)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Domain.Geometry (divideRoundingUp)
import Features.Layout.Settings (Settings, referenceFontSize, settingsAt)
import Features.Layout.Style (Style, StyleErrors, mkStyle)
import Features.Notation (diagrams)
import Format.Svg (SvgErrors, serialize)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', readTextFile, writeTextFile)
import Program.Render (checkedAnalysis, documentsFor, drawerFor)
import Test.Deferred (deferred)
import Test.FontDisk (garamondDrawerFiles)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.LayoutFixtures (laidOut)
import Test.Analyses (validated)
import Test.Metrics (fixedMetricsAt)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

foreign import sha256Hex ∷ String → String

-- | P3-T02b's rows, in the table's order.
hashedRows ∷ Array String
hashedRows =
  [ "D08"
  , "D09"
  , "D10"
  , "D11"
  , "D15"
  , "D16"
  , "DS03"
  , "DS04"
  , "DS05"
  , "DS06"
  , "DS07"
  ]

hashedDirectory ∷ String
hashedDirectory = ".build/corpus/hashed"

corpusHashesSpec ∷ Spec Unit
corpusHashesSpec = describe "P3-T02b's corpus rows, hashed" do
  it "writes each row's drawing in both metrics, with its hash"
    $ deferred \_ → do
        files ← liftEffect garamondDrawerFiles
        garamondLines ← for hashedRows (written "garamond" (garamondOf files))
        fixedLines ← for hashedRows (written "fixed" fixedOf)
        liftEffect
          ( writeTextFile UTF8 (hashedDirectory <> "/hashes.txt")
              (joinWith "\n" (garamondLines <> fixedLines) <> "\n")
          )
        (garamondLines <> fixedLines) `shouldEqual` baseHashes

-- | The kept drawings, including DS05's light arms tucked into its lines.
baseHashes ∷ Array String
baseHashes = Array.zipWith (lineOf "garamond") hashedRows garamondHashes
  <> Array.zipWith (lineOf "fixed") hashedRows fixedHashes
  where
  lineOf metric id hash = joinWith " " [ metric, id, hash ]

-- | EB Garamond hashes, in `hashedRows`'s order.
garamondHashes ∷ Array String
garamondHashes =
  [ "9e59351f36da2a3e28e6a4ceeafa122f7e22740aed6e49a6cccad046e106a653"
  , "ab5368075e6fe47340cd1886d43488e3448b5bdecc337774efba458d060a3a7f"
  , "0bc36e49563f77a8f45a5123a7327eb37f5d8db4672dd1831edd1d23aad4ae23"
  , "84bf195ba06cbc5108578144f4f7a6bdb252d5ce2711df82a1f90532b76c41a6"
  , "f22c6ec284635154031788e58df6a28352268c7d70e15aecbde3108120fc3ebc"
  , "72bbc57e15cdbf0cbd7bddf8acd427b5184baa88b4a866d79f9ffda8506daadd"
  , "e8f6851879edbe00a4dc7ff20ccf2ff5d0df4588af76bef0c06e2599a0277fac"
  , "a94ce32a10f7821d9361635e1d63dd9b98e51b1b16a9dea3f79bd86c26093924"
  , "d8c0b3e17afa4a42f36fb29d7ce8eff9b210a17cd60b77ccad6d0659f16daa98"
  , "f10294e7d3103fe968e25cebbad1d5f69da69d15e26c83bf1c915a183301e5f3"
  , "e3467399cf9dcdbbca136e25e1ac7b08ce13d0fb8f8a8a67a6269d1b62b76344"
  ]

-- | Fixed-metric hashes, in `hashedRows`'s order.
fixedHashes ∷ Array String
fixedHashes =
  [ "7ad8a6e6252f16fe4b8712ca7c4ca587f94183f99161ffd9fdd676c2646efad4"
  , "36c9ace01c90400ff0aac355c7ac390ad9217760917ebe728679cab1aab4d839"
  , "2096fd7a43429a4467f802b6d07757737462ca739cdd13d02fc6d43922d345d5"
  , "051dec8afa00b3f2a4532a5ffc40b55043b53c9742901294a4da935a3c7cf620"
  , "e58d62b340eb338d9a8a5c5aa6ce49e4fea06f8abbcbafcfb1b1b70987d1c11f"
  , "e46093f321bfe30c4e0ac353c53d981a6af2b51e8ace40897e894178a9ea9dac"
  , "25b1b1abcba83424ceedd51959dce73dfa3b13f87a770add0fbeeebbdb04f2ca"
  , "6c597d638768296ace9eabc7d3326adbd82f00836cf3d20ccd8f552e9c692ace"
  , "4ddbd5dc70414679fc84406e71a9f5b938ffccceadcf0314fabd6ffc2d1c8ccc"
  , "373ada230c8e4a1169df58535ee6292982724b8be721db4e2cc14fb0dd20de40"
  , "af8c5585328529e721035f1f33467bb715de6302edbc6d5a2aacb41803b427cc"
  ]

-- | The row's first document, drawn by the drawer given, written under
-- | the metric's directory; its hash line.
written
  ∷ String
  → (String → Either String String)
  → String
  → Aff String
written metric documentOf id = do
  text ← liftEffect
    (readTextFile UTF8 ("docs/corpus/phase-3/" <> id <> ".json"))
  liftEffect (mkdir' directory { recursive: true, mode: mkPerms all all all })
  either refuse writeOne (documentOf text)
  where
  directory = hashedDirectory <> "/" <> metric
  refuse reason = fail (id <> ": " <> reason) $> ""
  writeOne document = do
    liftEffect (writeTextFile UTF8 (directory <> "/" <> id <> ".svg") document)
    pure (joinWith " " [ metric, id, sha256Hex document ])

-- | The first document as `pinnule render` draws it in EB Garamond.
garamondOf
  ∷ { metrics ∷ String, descenders ∷ String, descendersPath ∷ String }
  → String
  → Either String String
garamondOf files text = lmap (joinWith "; ") do
  drawer ← drawerFor "eb-garamond" files
  valid ← checkedAnalysis text
  NonEmptyArray.head <$> documentsFor drawer valid

-- | The first drawing with the fixed metric at the production size.
fixedOf ∷ String → Either String String
fixedOf text = do
  analysis ← lmap show (decodedAnalysis text)
  valid ← lmap show (validated analysis)
  style ← lmap show (checkedFixedStyle settings)
  drawing ← laidOut style (NonEmptyArray.head (diagrams valid))
  serialized drawing
  where
  settings = fixedSettings unit
  serialized drawing = lmap show
    ( serialize svgStyle drawing
        ∷ Either (Variant (SvgErrors ())) String
    )
  svgStyle =
    { fontFamily: settings.fontFamily
    , fontInstance: defaultInstance
    , margin: settings.margin
    , embeddedFont: Nothing
    }

fixedSettings ∷ Unit → Settings
fixedSettings _ = settings { textGap = gap, hangGap = gap }
  where
  settings = settingsAt referenceFontSize
  gap = divideRoundingUp referenceFontSize 4

checkedFixedStyle ∷ Settings → Either (Variant (StyleErrors ())) Style
checkedFixedStyle settings = mkStyle (fixedMetricsAt referenceFontSize) settings
