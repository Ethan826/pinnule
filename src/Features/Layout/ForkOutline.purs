-- | What a fork tells whoever draws around it (P2-T05b rulings 3 and 4):
-- | each conjunct line's height and right end, the attachment points on
-- | those lines, its apexes, and its first shared attachment, all on the
-- | fork's own axes, the apex at y = 0 as measured.
module Features.Layout.ForkOutline
  ( Outline
  , movedOutline
  ) where

import Prelude

import Data.Maybe (Maybe)
import Domain.Geometry (Offset(..), Units)

-- | A fork's conjunct lines, each by its height and right end; the x of
-- | each attachment on them; the x of its opening and closing apexes, if
-- | it has them; and the x of its first shared attachment, if any.
type Outline =
  { lines ∷ Array { y ∷ Units, end ∷ Units }
  , attachments ∷ Array Units
  , opening ∷ Maybe Units
  , closing ∷ Maybe Units
  , firstShared ∷ Maybe Units
  }

-- | The outline moved by the offset.
movedOutline ∷ Offset → Outline → Outline
movedOutline (Offset offset) outline =
  { lines: map movedLine outline.lines
  , attachments: map along outline.attachments
  , opening: map along outline.opening
  , closing: map along outline.closing
  , firstShared: map along outline.firstShared
  }
  where
  along x = x <> offset.x
  movedLine line = { y: line.y <> offset.y, end: along line.end }
