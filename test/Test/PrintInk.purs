-- | The real EB Garamond outlines, including the accent on É, in the
-- | two placements that exercise G2b ruling 10.
module Test.PrintInk (printInkSpec) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Variant (Variant)
import Domain.Font (fontMetrics)
import Domain.TextMetrics (mkLength)
import Data.Either (Either, either, note)
import Domain.Geometry (Offset(..), Point(..), displace, fromInt, toBigInt)
import Effect (Effect)
import Effect.Class (liftEffect)
import JS.BigInt (BigInt)
import Test.Deferred (deferred)
import Test.ForkReading (labelNamed)
import Features.Layout.Style
  ( Style
  , StyleErrors
  , mkStyle
  , referenceFontSize
  , settingsAt
  )
import Test.GaramondLayout (drawnWith)
import Test.Fonts (ebGaramond)
import Test.LayoutDiagrams (clause, slotOf)
import Test.Spec (Spec, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Position = { x ∷ BigInt, y ∷ BigInt }
type Ink = { separated ∷ Boolean, overlaps ∷ Boolean }

foreign import printInkImpl ∷ Position → Position → Effect Ink

printInkSpec ∷ Spec Unit
printInkSpec = it "clears Élan under gypsy and detects ink moved into it"
  $ deferred \_ → do
      font ← ebGaramond
      either fail compareInk do
        table ← lmap show font
        size ← note "invalid production font size" (mkLength referenceFontSize)
        let
          checked =
            mkStyle (fontMetrics table size) (settingsFor unit)
              ∷ Either (Variant (StyleErrors ())) Style
        style ← lmap show checked
        drawing ← drawnWith style diagram
        upper ← note "no gypsy" (labelNamed "gypsy" drawing)
        lower ← note "no Élan" (labelNamed "Élan" drawing)
        pure { upper: upper.start, lower: lower.start }
  where
  settingsFor _ = settingsAt referenceFontSize
  diagram = clause (slotOf "gypsy" [ "Élan" ]) (slotOf "rests" []) []
  compareInk { upper, lower } = do
    clear ← liftEffect (printInkImpl (position upper) (position lower))
    clear `shouldEqual` { separated: true, overlaps: false }
    -- Moving up 150 whole steps preserves the slanted baseline's gap.
    let
      moved = displace lower (Offset { x: fromInt (-4950), y: fromInt (-8400) })
    crossed ← liftEffect (printInkImpl (position upper) (position moved))
    crossed `shouldEqual` { separated: false, overlaps: true }

position ∷ Point → Position
position (Point point) = { x: toBigInt point.x, y: toBigInt point.y }
