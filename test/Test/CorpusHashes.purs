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
  [ "df2bef0bc0326b5dc7646b3f5e2bef667bb60cd3022b9a9e9ff168512576e78d"
  , "1027fd80cd8bd830cdcd246958f2cfc38b9e18c29cf1d91f45f26db347b0f04b"
  , "0f044dde5f2362c2c8858ce22575d0cb865272d96382c712b3c3ee72c64fc343"
  , "d9fca13bd884a92658fbbe49596dd193e98bb2ea6b12b4e15f7e0168c4a99a53"
  , "f6907085ec280611436585d1a991f1900236e7f50b401fb3eaebc7953d3179b4"
  , "cc009790d74b077ccc7f8b6d374252fbb4fbe457d8357bc7c28622cd587e82be"
  , "5e41158c9726d0543f2944476d75feec4e05a989f5a2c1db08669746464c7747"
  , "ec9d31629d18710c1a53dc904674dbb6ee385d68722a21d5f9a04cf9b84a8251"
  , "0413b6ff6094a90f54623c27e22ec3a1f9cb5109b96ef79a8f2c7a1d2314d6b0"
  , "f3dedbd5fec2ce717f8ae3ce709d67fded1a50ad7b019c53281dc974844e0826"
  , "68f4aa3561d59ddf5aa7856fdd96179baf5e20d84654024ea1d2734daacdf71d"
  ]

-- | G2a's fixed-metric hashes, in `hashedRows`'s order.
fixedHashes ∷ Array String
fixedHashes =
  [ "04a21af61c23a0d4caa89de149f4e919f7ece7549370a4468e321e52f121415d"
  , "de613df6fe4bfc278682e0d1ed58ec7f6b1a0f6d7e701649d7d5f2eb4c81175e"
  , "48cb0234adb2ffc1e1aba6d6f413bc6372c7b89470a1560fa3ad508282e76625"
  , "730797186a0fba9b29d2d021c3a7daf95942e221467b389ed1c3ee7f71a93669"
  , "c8e0560dd5ece7343c90b27cdf1cc335728c57e96124f041c4011d49e7323a6a"
  , "d1aa9f19598cc296a0da9a6ff53005a971ce34abe6fb1a2dd07604179f469a33"
  , "6c041edf7271dc96148e5e4611310b6538a78170b1939031f6929923209ab1ae"
  , "7359a6167f08d39c849f10005ef939bcb7b1f0d9d214812a236980fb0938864b"
  , "26720ff293bbc13e9193a41f434c81544b71c97e5bc2876f873b807185dc5dab"
  , "140f2914b354d64926255813ab34684975f3440e047179465f703a1a2b05c9db"
  , "b44a5dfcaf923b23877be083c8e4c18097e4bb63579117af58666430baf78f5f"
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
