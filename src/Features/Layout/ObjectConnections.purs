-- | Connectors on a centered phrase object's horizontal (G2c ruling 8).
module Features.Layout.ObjectConnections (reconnectObject) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Foldable (foldM, foldl)
import Domain.Diagram (Port(..))
import Domain.Fragment (Fragment, Pending(..), shift)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , negateUnits
  , times
  )
import Domain.Shear (moveRay, moveShelf)
import Features.Layout.ConnectorPending (pendingRemoved)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.ObjectCenter (Position, centeredObject, wordsBegin)
import Features.Layout.Slot (SlotParts)
import Features.Layout.SlotClauses (connectPending, portedAtEnd, portedAtMiddle)
import Features.Layout.Style (Style)

-- | Refit a port and any clauses pending on the object itself. If a ray
-- | needs more line, growing by twice the overrun keeps the words and
-- | modifiers centered and leaves the anchor on the horizontal.
reconnectObject
  ∷ Style → Port → SlotParts → Position → Either LayoutFailure Fragment
reconnectObject style port original position
  | port == NoPort && emptyReservations original.fragment =
      pure (centeredObject original position)
  | otherwise = checked
      where
      checked = connectedAt style port original position >>= withinLine
      withinLine fragment
        | overrun fragment > mempty = recentered fragment
        | otherwise = pure fragment
      recentered fragment = connectedAt style port original
        (grown position (overrun fragment))
      overrun fragment =
        xOf fragment.anchors.right <> negateUnits (xOf position.end)
      grown current distance =
        { words: current.words <> distance
        , branches: current.branches <> distance
        , end: displace current.end (along (times 2 distance))
        }

emptyReservations ∷ Fragment → Boolean
emptyReservations fragment = Array.null fragment.rays
  && Array.null fragment.shelf
  && Array.null fragment.pending

connectedAt
  ∷ Style → Port → SlotParts → Position → Either LayoutFailure Fragment
connectedAt style port original position =
  foldM pendingOn withPort (ownedPending original)
  where
  placed = keepReservations original position (centeredObject original position)
  moved =
    { fragment: placed
    , words: shift position.words original.words
    , branches: map (shift position.branches) original.branches
    }
  withPort = case port of
    LineEnd → endPort moved
    SlantMiddle → middlePort moved
    _ → placed
  endPort parts = (portedAtEnd style parts).fragment
  middlePort parts = (portedAtMiddle style parts).fragment
  start = Point
    { x: wordsBegin original <> position.words, y: yOf position.end }
  pendingOn fragment (Pending clause) =
    connectPending style start fragment clause.clause

ownedPending ∷ SlotParts → Array Pending
ownedPending original = Array.difference original.fragment.pending
  (Array.concatMap _.pending original.branches)

-- | Any reservations supplied on the slot itself move with its words.
-- | Pending clauses and reservations of branches are placed separately.
keepReservations ∷ SlotParts → Position → Fragment → Fragment
keepReservations original position placed = placed
  { rays = placed.rays <> map (moveRay offset) rays
  , shelf = placed.shelf <> map (moveShelf offset) shelf
  }
  where
  offset = along position.words
  unanchored = foldl remove original.fragment (ownedPending original)
  remove fragment (Pending clause) = pendingRemoved clause.anchor fragment
  rays = Array.difference unanchored.rays
    (Array.concatMap _.rays original.branches)
  shelf = Array.difference unanchored.shelf
    (Array.concatMap _.shelf original.branches)

along ∷ Units → Offset
along x = Offset { x, y: mempty }

xOf ∷ Point → Units
xOf (Point point) = point.x

yOf ∷ Point → Units
yOf (Point point) = point.y

