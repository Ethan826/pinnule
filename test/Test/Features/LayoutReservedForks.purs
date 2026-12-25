-- | A fork's placements, and the bound a coordination's row takes from a
-- | band fit, respect a ray (P3-T02a ruling 3; review 1, F1 and F2; the
-- | list in `Domain.Extent`'s header), each given a ray no Phase 2
-- | construct makes yet:
-- |
-- | - a conjunct stacked below one with a downward ray across it, moved
-- |   down until it clears the ray (`Features.Layout.ForkStack`);
-- | - a compound appositive's ")" moved on past a ray of the fork, and
-- |   its "(" refused across one (`Features.Layout.Apposed`,
-- |   `Features.Layout.Parentheses`);
-- | - a fork's closing arm across a ray of its upper conjunct, refused
-- |   (`Features.Layout.ForkDraw`; review 2, N2);
-- | - a row's least gap for a part (`Features.Layout.CoordinationRow`,
-- |   `gapAtLeast`), a band fit with no rays, still no more than the gap
-- |   a fragment holding the part takes when a ray widens it.
-- |
-- | Each crossing is judged by the polygons of `Test.Overlap`, apart
-- | from layout's code.
module Test.Features.LayoutReservedForks
  ( layoutReservedForksSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..), note)
import Data.Foldable (foldl)
import Data.Lazy (force)
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Diagram (Role(..))
import Domain.Extent (columnsOf, merge, noExtent)
import Domain.Fragment (Fragment, lower)
import Domain.Geometry (Offset(..), Point(..), Units, displace, fromInt)
import Domain.Shear (Heading(..), Ray, rayFrom)
import Domain.Slope (threeFour)
import Features.Layout.Apposed (ApposedParts, apposedParts)
import Features.Layout.CoordinationRow (gapAtLeast, gapUsed, startedWith)
import Features.Layout.Failure (LayoutFailure, reservedCrossed)
import Features.Layout.Fork (ForkParts)
import Features.Layout.ForkDraw (bodyOf)
import Features.Layout.ForkFrame (Frame)
import Features.Layout.ForkStack (stackedClear)
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style, settingsOf)
import Test.Deferred (deferred)
import Test.Features.LayoutReservedPlacements
  ( boxFragment
  , connectorWidth
  , probeAt
  )
import Test.Generators (at)
import Test.LayoutFixtures (referenceStyle)
import Test.Overlap (Polygon, interiorsMeet)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutReservedForksSpec ∷ Spec Unit
layoutReservedForksSpec =
  describe "Features.Layout, a fork's placements and a row's bound, a ray" do
    it "stacks a conjunct down until it clears a ray of the one above"
      $ deferred \_ → stackCrossings unit `shouldEqual` Right []
    it "moves an appositive's \")\" on past a ray of its fork"
      $ deferred \_ → closingCrossings unit `shouldEqual` Right []
    it "refuses an appositive's \"(\" across a ray of its fork"
      $ deferred \_ → (map (const unit) <$> openingAcross unit)
          `shouldEqual` Right
            (Left (reservedCrossed { placement: parenthesized }))
    it "refuses a fork's closing arm across a ray of its upper conjunct"
      $ deferred \_ → armAcross unit
          `shouldEqual` Right
            { rayed: Left (reservedCrossed { placement: forkDrawn })
            , plain: Right unit
            }
    it "keeps a row's least gap for a part below the gap a ray widens"
      $ deferred \_ → rowBound unit
          `shouldEqual` Right { bounded: true, widened: true }

parenthesized ∷ String
parenthesized = "a parenthesis around a compound appositive"

forkDrawn ∷ String
forkDrawn = "a fork's arms, joiner and labels"

-- | A closing fork's body (`Features.Layout.ForkDraw`, review 2, N2):
-- | lines at -400 and 400 from 0 to 2000, its apex at (2300, 0), its
-- | joiner at x = 2800; the upper conjunct a box from (0, -300) to
-- | (1800, 20), the lower from (0, -300) to (1000, 20), each given with
-- | its line at y = 0. With a ray down from (1700, 20) on the upper
-- | conjunct, at u = 1985 once lowered, the lower arm, from u = 1700 to
-- | 2300, crosses it, and nothing else does; without, the body is drawn.
armAcross
  ∷ Unit
  → Either String
      { rayed ∷ Either LayoutFailure Unit, plain ∷ Either LayoutFailure Unit }
armAcross _ = do
  style ← force referenceStyle
  let
    upper = boxFragment style 0 (-300) 1800 20
    lower' = boxFragment style 0 (-300) 1000 20
    ray = rayFrom Downward (connectorWidth style) (at 1700 20)
    drawn conjuncts = unit <$ bodyOf style roles closingFrame conjuncts
  pure
    { rayed: drawn [ upper { rays = [ ray ] }, lower' ]
    , plain: drawn [ upper, lower' ]
    }
  where
  roles = { role: Secondary, joinerRole: Connector }

closingFrame ∷ Frame
closingFrame =
  { slope: threeFour
  , lightArm: Nothing
  , lines: [ lineAt (-400), lineAt 400 ]
  , joiner: { x: fromInt 2800, top: fromInt (-400), bottom: fromInt 400 }
  , opening: Nothing
  , closing: Just (fromInt 2300)
  , labels: []
  , link: Nothing
  }
  where
  lineAt y =
    { y: fromInt y, from: fromInt 0, to: fromInt 2000, gaps: [], outer: true }

-- | Two conjuncts, each a box from (0, -300) to (2000, 20), the first
-- | with a ray down from (1000, 20): where the second's shapes meet the
-- | ray's connector, stacked an em / 16 apart.
stackCrossings ∷ Unit → Either String (Array String)
stackCrossings _ = do
  style ← force referenceStyle
  let
    height = (settingsOf style).bandHeight
    box = boxFragment style 0 (-300) 2000 20
    ray = rayFrom Downward (connectorWidth style) rayStart
    stackable rays =
      { columns: foldl merge noExtent (map (columnsOf height) box.shapes)
      , room: fromInt 0
      , least: fromInt 0
      , reserved: { shapes: box.shapes, rays, shelf: [] }
      }
    offsets = stackedClear threeFour (fromInt 62)
      [ stackable [ ray ], stackable [] ]
    depth = fromMaybe (fromInt 0) (Array.index offsets 1)
    second = lower height depth box
  pure (crossingsOf (probeAt style rayStart) second.shapes)
  where
  rayStart = at 1000 20

-- | A fork whose body is a box from (0, -700) to (2000, 420), its lines
-- | at -400 and 400 ending at 2000, with a ray down from (1900, 0),
-- | after a noun: where the moved appositive's curves meet the ray's
-- | connector.
closingCrossings ∷ Unit → Either String (Array String)
closingCrossings _ = do
  style ← force referenceStyle
  apposed ← lmap show
    (apposedParts style (nounParts style) (forkWith style (down style)))
  appositive ← note "no appositive" (Array.last apposed.parts.branches)
  let
    moved = displace rayStart (Offset { x: leftOf appositive, y: fromInt 0 })
  pure (crossingsOf (probeAt style moved) (Array.drop 1 appositive.shapes))
  where
  rayStart = at 1900 0
  down style = rayFrom Downward (connectorWidth style) rayStart

-- | The same fork with a ray up from (200, 600), across "(".
openingAcross ∷ Unit → Either String (Either LayoutFailure ApposedParts)
openingAcross _ = do
  style ← force referenceStyle
  pure (apposedParts style (nounParts style) (forkWith style (up style)))
  where
  up style = rayFrom Upward (connectorWidth style) (at 200 600)

nounParts ∷ Style → SlotParts
nounParts style = { fragment: noun, words: noun, branches: [] }
  where
  noun = boxFragment style (-1000) (-300) (-500) 20

forkWith ∷ Style → Ray → ForkParts
forkWith style ray =
  { parts: { fragment: body { rays = [ ray ] }, words: body, branches: [] }
  , gaps: []
  , outline:
      { lines: [ lineAt (-400), lineAt 400 ]
      , attachments: []
      , opening: Just (fromInt 0)
      , closing: Nothing
      , firstShared: Nothing
      }
  }
  where
  body = boxFragment style 0 (-700) 2000 420
  lineAt y = { y: fromInt y, end: fromInt 2000 }

-- | How far right of x = 0 the fragment's stretch starts.
leftOf ∷ Fragment → Units
leftOf fragment = xOf fragment.anchors.left
  where
  xOf (Point point) = point.x

-- | A conjunct from (-1000, 0) to (0, 500), with a ray down from (0,
-- | 500), placed before one from (0, 2000) to (1000, 3000): whether the
-- | least gap for the part it draws, with no ray, is no more than the
-- | gap it takes, and whether its ray widens that gap.
rowBound ∷ Unit → Either String { bounded ∷ Boolean, widened ∷ Boolean }
rowBound _ = do
  style ← force referenceStyle
  let
    plain = boxFragment style (-1000) 0 0 500
    rayed = plain
      { rays = [ rayFrom Downward (connectorWidth style) (at 0 500) ] }
    placed = startedWith (boxFragment style 0 2000 1000 3000)
    width = fromInt 100
    part =
      { extent: plain.extent, bands: zero, along: fromInt 0, fixed: noExtent }
    used = gapUsed style placed width rayed
  pure
    { bounded: gapAtLeast style placed width part <= used
    , widened: used > gapUsed style placed width plain
    }

-- | Each shape the probe meets, shown.
crossingsOf ∷ Polygon → Array Polygon → Array String
crossingsOf probe shapes = map show (Array.filter (interiorsMeet probe) shapes)
