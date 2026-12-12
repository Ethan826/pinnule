-- | The drawings of P3-T02b's corpus rows (D08 to D11, D15, D16, DS03 to
-- | DS07) in both metrics, written with their SHA-256 hashes, so a later
-- | tranche can show that none of them changed (P3-T02c's compatibility
-- | row). In EB Garamond each is drawn as `pinnule render` draws it; with
-- | the fixed metric, with the fixtures' settings and serialized with the
-- | fixtures' typeface and margin. The drawings go to
-- | `.build/corpus/hashed/<metric>/<ID>.svg` and the hashes, one line
-- | each as `<metric> <ID> <hash>`, to `.build/corpus/hashed/hashes.txt`,
-- | and the hashes must be those at the tranche's base.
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
import Data.Maybe (Maybe(..), fromMaybe)
import Data.String (joinWith)
import Data.Traversable (for, traverse)
import Data.Variant (Variant)
import Domain.FontInstance (defaultInstance)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Format.Svg (SvgErrors, serialize)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', readTextFile, writeTextFile)
import Program.Render (checkedAnalysis, documentsFor, drawerFor)
import Test.Deferred (deferred)
import Test.FontDisk (garamondDrawerFiles)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.LayoutFixtures (drawn, fixtureSettings)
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

-- | Each row's hash line at P3-T02c's base (tree 3a22484), as `written`
-- | gives it: no drawing of P3-T02b's may change.
baseHashes ∷ Array String
baseHashes = Array.zipWith (lineOf "garamond") hashedRows garamondHashes
  <> Array.zipWith (lineOf "fixed") hashedRows fixedHashes
  where
  lineOf metric id hash = joinWith " " [ metric, id, hash ]

-- | The base's EB Garamond hashes, in `hashedRows`'s order.
garamondHashes ∷ Array String
garamondHashes =
  [ "224c8b34820e377ffffd62f23e8a89305fa615fb36455e262de275b248b8b5d4"
  , "6a683f0a17b930ae73ce2812e7e2db36ea773450d87c049b59a32ae2a701fced"
  , "870d6f93c3412ce3f2997c837a358ae646a66f086881ed8352ccd81384d80ca8"
  , "629db6a567ae6445c387e080b635e8b308d8bdded614ccafbf445ea999489a48"
  , "71e5031a1148221041e50c33dee9c06b9d5ffcc7045d64fcc1ab73ad625199a5"
  , "87021cb03afe93d2925fd552b9096ed814c54441ef0a78d0674606c3821c8894"
  , "fa2aeaf846696e02f1344170bc602a4722ddc7854ef2f84c77745ec342f03648"
  , "35f9a3af92142038fcaa219a4a3c34675a910cd1641b8d37cd854b8d7ee4d091"
  , "fe0f3258619ea8797b6dba8eebbafe086f52684d6d72be2cabd476fb62307821"
  , "d7578190fde69108afc5c9f40e244902d2ed667ab5d537aa2d7367428bfc3d4d"
  , "ca6b029e6de825eb817af925f47bb24bfae8b7f76af066b7cb9dd3faa840bc29"
  ]

-- | The base's fixed-metric hashes, in `hashedRows`'s order.
fixedHashes ∷ Array String
fixedHashes =
  [ "373536ca0158b658b02017861f074b6ed13268cf8997440d98a17846e0a6515e"
  , "bab7302c96168b65b5a0efceb102f5da061d2683d775d8812b11ae1c0be505a5"
  , "79fe76bc85d2c99384872f84f1967ce4a5938795f66abcb6e54e747ecb537dbd"
  , "9fab545a997049b4668dd36a66e8992b70e56bad8e655c9edb01408866b6f3ed"
  , "9bac77bf52c2fc7ab290bfb90768ee89bab841f448319a6549f2107f21ecca2b"
  , "ea9a6bc6015bf300bb7268a8cacf017ca45fb0bd5917db007e7425322ba1b3c4"
  , "3c0ae15a5aae800aa322ca227cc5aa59708f684bce63bd176cd0ee0d42e406f3"
  , "73a04772ad5c056196d1dc7dd1a824b92e390f9021ecfa5213ded6daf59a44c1"
  , "eb915745147ae820179b55d1d4398a0dd3baf19cea5e8556662a9bee53a471de"
  , "97779b843a12c57799364777b9782cdcc3f2942ed0f1ab3bf9fc2ce79b4090eb"
  , "d7f389b4c7b71c83d29804dd1c79fea945c7153d054a7fdabe65f2a2910fe02a"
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

-- | The first drawing with the fixed metric and the fixtures' settings,
-- | serialized with their typeface and margin.
fixedOf ∷ String → Either String String
fixedOf text = do
  analysis ← lmap show (decodedAnalysis text)
  drawings ← drawn fixtureSettings analysis
  documents ← traverse serialized drawings
  pure (fromMaybe "" (Array.head documents))
  where
  serialized drawing = lmap show
    ( serialize svgStyle drawing
        ∷ Either (Variant (SvgErrors ())) String
    )
  svgStyle =
    { fontFamily: fixtureSettings.fontFamily
    , fontInstance: defaultInstance
    , margin: fixtureSettings.margin
    , embeddedFont: Nothing
    }
