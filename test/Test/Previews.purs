-- | Writes the three reference sentences as SVG to `.build/previews/`
-- | (T03 ruling 9), drawn with the fixed metric and the reference style,
-- | for the owner to judge by eye. The directory is ignored by git.
module Test.Previews (previewsSpec) where

import Prelude

import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.Variant (Variant)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout.Style (referenceSettings)
import Format.Svg (SvgErrors, serialize)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', readTextFile, writeTextFile)
import Test.Analyses (clearThinking, coldRain, loveConquers)
import Test.LayoutFixtures (drawn)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Preview = { name ∷ String, analysis ∷ Analysis }

previewDirectory ∷ String
previewDirectory = ".build/previews"

previews ∷ Array Preview
previews =
  [ { name: "love-conquers", analysis: loveConquers }
  , { name: "clear-thinking", analysis: clearThinking }
  , { name: "cold-rain", analysis: coldRain }
  ]

previewsSpec ∷ Spec Unit
previewsSpec = describe "previews for the owner" do
  it "writes each reference sentence's SVG to .build/previews" do
    liftEffect (mkdir' previewDirectory { recursive: true, mode: perms })
    for_ previews writePreview
  where
  perms = mkPerms all all all

-- | Writes one preview and reads it back.
writePreview ∷ Preview → Aff Unit
writePreview preview = either refuse write (documentOf preview.analysis)
  where
  refuse reason = fail (preview.name <> ": " <> reason)
  write document = do
    liftEffect (writeTextFile UTF8 (pathOf preview) document)
    written ← liftEffect (readTextFile UTF8 (pathOf preview))
    written `shouldEqual` document

pathOf ∷ Preview → String
pathOf preview = previewDirectory <> "/" <> preview.name <> ".svg"

-- | The first alternative's drawing as an SVG document.
documentOf ∷ Analysis → Either String String
documentOf analysis = drawn referenceSettings analysis >>= firstDocument
  where
  firstDocument drawings = case drawings of
    [ drawing ] → svgOf drawing
    _ → Left "expected one alternative"

svgOf ∷ Drawing → Either String String
svgOf drawing = either (Left <<< show) Right closed
  where
  style =
    { fontFamily: referenceSettings.fontFamily
    , margin: referenceSettings.margin
    }
  closed = serialize style drawing ∷ Either (Variant (SvgErrors ())) String
