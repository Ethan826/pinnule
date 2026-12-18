-- | The drawings of P3-T02b's corpus rows (D08 to D11, D15, D16, DS03 to
-- | DS07) in both metrics, written with their SHA-256 hashes, so a later
-- | tranche can show that none of them changed (P3-T02c's compatibility
-- | row). In EB Garamond each is drawn as `pinnule render` draws it; with
-- | the fixed metric, at the production size with the fixtures' quarter-em
-- | gaps. The drawings go to
-- | `.build/corpus/hashed/<metric>/<ID>.svg` and the hashes, one line
-- | each as `<metric> <ID> <hash>`, to `.build/corpus/hashed/hashes.txt`,
-- | and the hashes must match the drawings pinned after G2c.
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

-- | Each row's hash line after G2c.
baseHashes ∷ Array String
baseHashes = Array.zipWith (lineOf "garamond") hashedRows garamondHashes
  <> Array.zipWith (lineOf "fixed") hashedRows fixedHashes
  where
  lineOf metric id hash = joinWith " " [ metric, id, hash ]

-- | EB Garamond hashes, in `hashedRows`'s order.
garamondHashes ∷ Array String
garamondHashes =
  [ "df2bef0bc0326b5dc7646b3f5e2bef667bb60cd3022b9a9e9ff168512576e78d"
  , "89eb9493dcdd947086aa10fdc76f0e2a03616eaa37e93abea1d9a43f13fb9795"
  , "06e1207c6d2c0b2f02c6c432329a4469e15f6c48a558a71cf87f9a0230362be6"
  , "7124c3c1065194be020573d5c605ba28495af50d6e9cf2c0b2408b103fa633f8"
  , "6dfdc6c26eee60f0459dce69f4d6a9a95c6ebb75f5d7a6f2e2d082d84bd5a581"
  , "cc009790d74b077ccc7f8b6d374252fbb4fbe457d8357bc7c28622cd587e82be"
  , "5e41158c9726d0543f2944476d75feec4e05a989f5a2c1db08669746464c7747"
  , "ec9d31629d18710c1a53dc904674dbb6ee385d68722a21d5f9a04cf9b84a8251"
  , "0413b6ff6094a90f54623c27e22ec3a1f9cb5109b96ef79a8f2c7a1d2314d6b0"
  , "25b5b9c5d975d12e998004823061a0bfbef718ec1c1e9f1aa9d0a8bbf2653cb3"
  , "68f4aa3561d59ddf5aa7856fdd96179baf5e20d84654024ea1d2734daacdf71d"
  ]

-- | Fixed-metric hashes, in `hashedRows`'s order.
fixedHashes ∷ Array String
fixedHashes =
  [ "04a21af61c23a0d4caa89de149f4e919f7ece7549370a4468e321e52f121415d"
  , "c1104992135b976f1a170b3f50625be0e23f0872c2a495b9ed44c02d15ae507c"
  , "d3cc7efdc5e9823cfad09b8d6de2d6e32ed1080be76355c877182ed10fbf7112"
  , "73cd548a0bf8358d36ae457b4b6a4904f2894b1c0663b05a7b9651148003a8c3"
  , "dbf09e639aeadf8c14c210089c7928cbf915aeec4d0d39a82fd173beda43a221"
  , "d1aa9f19598cc296a0da9a6ff53005a971ce34abe6fb1a2dd07604179f469a33"
  , "6c041edf7271dc96148e5e4611310b6538a78170b1939031f6929923209ab1ae"
  , "7359a6167f08d39c849f10005ef939bcb7b1f0d9d214812a236980fb0938864b"
  , "26720ff293bbc13e9193a41f434c81544b71c97e5bc2876f873b807185dc5dab"
  , "4632763a672763678e7c8fa638ea80b473469e064348193bd60ef75826b92796"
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
