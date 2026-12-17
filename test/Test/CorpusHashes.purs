-- | The drawings of P3-T02b's corpus rows (D08 to D11, D15, D16, DS03 to
-- | DS07) in both metrics, written with their SHA-256 hashes, so a later
-- | tranche can show that none of them changed (P3-T02c's compatibility
-- | row). In EB Garamond each is drawn as `pinnule render` draws it; with
-- | the fixed metric, at the production size with the fixtures' quarter-em
-- | gaps. The drawings go to
-- | `.build/corpus/hashed/<metric>/<ID>.svg` and the hashes, one line
-- | each as `<metric> <ID> <hash>`, to `.build/corpus/hashed/hashes.txt`,
-- | and the hashes must match G2a's drawings.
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

-- | Each row's hash line after G2a's change of unit.
baseHashes ∷ Array String
baseHashes = Array.zipWith (lineOf "garamond") hashedRows garamondHashes
  <> Array.zipWith (lineOf "fixed") hashedRows fixedHashes
  where
  lineOf metric id hash = joinWith " " [ metric, id, hash ]

-- | G2a's EB Garamond hashes, in `hashedRows`'s order.
garamondHashes ∷ Array String
garamondHashes =
  [ "4c8a12a0007c07b5d8e9d16c3ece99d4245e1278385f3c872b7c408e0723af52"
  , "1871b91ddb1abc9dd724eb2fc94955caf33f89d2cae09d9fa2e17fdd0fb1570e"
  , "a7d19cf0c1bb40d21275c8a9f9ab397a8042831e700c8d0677618b6f8b38ec06"
  , "1cb9120f303b3fd6c10363392cb78fc4e40a14dc799f4caf6c09c44f662a32ac"
  , "e276ece81cc9a343897dbdaefb7df89d3de6858dddd2290dc73453a3737a1081"
  , "a9be3268e9bace06dc258f77c58b45696da1505c419956b82ec62fe570434c38"
  , "85be9e8a484b58addee2652a15a48e1d9fcae661ef77a79d8469f2ca6c656706"
  , "0ad2aefcededb6e0ff96b4527eda680f79ab0491a271527164efd2172e1d9daa"
  , "99ccd308edebeedd0b9459b1c8bcc38d32060cd8022f8a9482c55f4ba93fa573"
  , "48d197d7b7aafda0935c7b00f5e2271be3e0f7c1277cd089dfd5823b164e2a98"
  , "9c727882760e8cb03a880e3e07a2b6b033e0013dcc663759be42a7aff83ad6ee"
  ]

-- | G2a's fixed-metric hashes, in `hashedRows`'s order.
fixedHashes ∷ Array String
fixedHashes =
  [ "91431a68d868b8ff1053729cfbdf990095bc58ef6a8215079629f3c338599624"
  , "8c1a99838a7ab23ebaf0b8dd43ee514d27767292765c87827dcfb1e9a4f69035"
  , "69067df897796a253b85c2b9e4d344dd4aaa4c719ab7a8c6071174c527a70019"
  , "23f1f84bd7171622810fdda397faf5cb29db235cc1fa4c9c18b61aff95a6d509"
  , "82ce7a819f849079e47345a0661b4fa79f4af2060028f654f88c383e8d3c71aa"
  , "d9dd37410a6d80e3c14b95fb5c58b13cef51fc4565a808953f44292853f2e266"
  , "ffa7c97873c890fbace63cd638c5a01754689a8a6d169f6efc636a857c4f7a62"
  , "5abd3f134d3d69b9324985825a2fef24d51f017e9eab9834838db89ab66b7474"
  , "c86ca101f147a67d264b40d62922fb09a65d186a12c2ad13937bc29729bda766"
  , "485b51cb137b4e2fba47eef20f90b287c879aacd43f3ce1e467ec23c588786be"
  , "951442a1b1785a49b7caa585164a78ed32e44e01cb9cfd762c06a8006c225a19"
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
