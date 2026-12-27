-- | Align a plain stretch's attachments with its words before adding
-- | a relative port or compound appositive (G2d ruling 2). A group that
-- | must move to clear a descender moves to the nearer side (G4c ruling
-- | 2, which supersedes G2d ruling 5).
-- | Simple appositions keep their groups' relative positions (R15).
module Features.Layout.SlotCenter
  ( centerGroup
  , leadingInset
  , trailingInset
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Apposition(..), Role, Slot)
import Domain.Fragment (shift)
import Domain.Geometry
  ( Point(..)
  , Units
  , divideRoundingUp
  , maxCorner
  , times
  )
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.LineDescenders (boxesOnLine)
import Features.Layout.ObjectCenter (centeredObject, relativeGroupShift)
import Features.Layout.Reserved (raysClear)
import Features.Layout.SlotParts (SlotParts)
import Features.Layout.Style (Style, hundredths, settingsOf, tallLetterOf)

leadingHundredths ∷ Int
leadingHundredths = 70

trailingHundredths ∷ Int
trailingHundredths = 64

-- | G2d ruling 2: the minimum first and last attachment insets.
leadingInset ∷ Style → Units
leadingInset = inset leadingHundredths

trailingInset ∷ Style → Units
trailingInset = inset trailingHundredths

-- | R15(1), Key p. 57 s. 14: each simple appositive's modifiers hang
-- | under its own word. LineStretch centers the full advance by moving
-- | the entire arrangement together.
centerGroup
  ∷ Style → Role → Units → Slot → SlotParts → Either LayoutFailure SlotParts
centerGroup style role height slot = case slot.appositive of
  Just (SimpleApposition _) → pure
  _ → centerPlainGroup style role height

centerPlainGroup
  ∷ Style → Role → Units → SlotParts → Either LayoutFailure SlotParts
centerPlainGroup style role height parts = do
  boxes ← boxesOnLine style role height parts.words.primitives
  let relative = relativeGroupShift style parts boxes
  let centered = shifted style parts relative
  centered <$ raysClear style "centered words and modifiers"
    (Array.cons centered.words centered.branches)

inset ∷ Int → Style → Units
inset count style = divideRoundingUp
  (times count (tallLetterOf style))
  hundredths

shifted ∷ Style → SlotParts → Units → SlotParts
shifted style parts relative =
  { fragment: assembled { bounds = bounds }
  , words: parts.words
  , branches
  }
  where
  assembled = centeredObject parts
    { words: mempty
    , branches: relative
    , end: endPoint
    }
  branches = map (shift relative) parts.branches
  bounds = foldl append parts.words.bounds (map _.bounds branches)
  positions = map attachment parts.fragment.anchors.attachments
  attachment (Point point) = point.x <> relative
  endPoint = Point
    { x: foldl max (xOf (maxCorner parts.words.bounds)) positions
        <> (settingsOf style).wordPadding
    , y: yOf parts.fragment.anchors.right
    }
  xOf (Point point) = point.x
  yOf (Point point) = point.y
