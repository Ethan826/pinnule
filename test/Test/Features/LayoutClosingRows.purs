-- | G2e1's three small solver witnesses, checked independently by
-- | enumerating widths in increasing total and lexicographic order.
module Test.Features.LayoutClosingRows (closingRowsSpec) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Diagram (Sides(..))
import Domain.Fragment (extentOfShapes, unconnected)
import Domain.Geometry (Point(..), boxOf, fromInt)
import Domain.Optimization.LineWidths
  ( Clearance
  , Location(..)
  , Stretch(..)
  , shortest
  )
import Features.Layout.ForkRows (Wall, printedWallRows, wallRows)
import Features.Layout.LineStretch (StretchContent)
import Features.Layout.TextBox (boxPolygon)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

closingRowsSpec ∷ Spec Unit
closingRowsSpec = describe "G2e1 joiner rows" do
  it "W1 grows for an upper conjunct's deep content" $ deferred \_ → do
    let
      stretches =
        [ stretch 4 6 [ { band: 0, right: 4 }, { band: 2, right: 20 } ] ]
    widths upper stretches [] `shouldEqual` Just [ big 39 ]
    Array.find w1 (Array.range 6 50) `shouldEqual` Just 39
  it "W2 walls only the last conjunct's line band" $ deferred \_ → do
    let
      stretches =
        [ stretch 3 5 [ { band: 0, right: 3 }, { band: 2, right: 25 } ] ]
    widths lower stretches [] `shouldEqual` Just [ big 6 ]
    Array.find w2 (Array.range 5 50) `shouldEqual` Just 6
  it "W3 keeps the first stretch least and grows the second" $ deferred \_ → do
    let
      stretches =
        [ stretch 2 5 [ { band: 0, right: 2 }, { band: 2, right: 20 } ]
        , stretch 2 5 [ { band: 0, right: 2 }, { band: 1, right: 3 } ]
        ]
    widths upper stretches dividerRows `shouldEqual` Just (map big [ 5, 18 ])
    Array.head (Array.sortWith order (Array.filter w3 candidates))
      `shouldEqual` Just { first: 5, last: 18 }
  it "walls the upper bands of a lower conjunct, and exempts the first"
    $ deferred \_ → do
        let
          stretches =
            [ stretch 4 6 [ { band: 0, right: 4 }, { band: -2, right: 20 } ] ]
        widths upper stretches [] `shouldEqual` Just [ big 7 ]
        widths lower stretches [] `shouldEqual` Just [ big 39 ]
  it "a both-sided fork walls content ten units left of its origin"
    $ deferred \_ → do
        let stretches = [ stretchFrom (-10) 4 6 [ { band: 0, right: 4 } ] ]
        let wall = upper { sides = OpeningAndClosing }
        -- The centered offset must be 10, so width = 4 + 2 × 10.
        widths wall stretches [] `shouldEqual` Just [ big 24 ]
  it "starts exactly a hair and half a dash beyond content in each wall band"
    $ deferred \_ → do
        -- A four-unit advance starts at floor((width − 4) / 2).
        -- To clear x = −10 by two units requires width 28. Unwalled
        -- bands keep the six-unit minimum width.
        let first = upper { sides = Opening }
        let last = lower { sides = Opening }
        let stretchAt band = [ stretchFrom (-10) 4 6 [ { band, right: 4 } ] ]
        map (printedWidth first <<< stretchAt) [ -2, 0, 2 ] `shouldEqual`
          map (Just <<< big) [ 6, 28, 28 ]
        map (printedWidth last <<< stretchAt) [ -2, 0, 2 ] `shouldEqual`
          map (Just <<< big) [ 28, 28, 6 ]
  it "keeps a hair at the end of a both-sided fork where the row binds"
    $ deferred \_ → do
        let wall = upper { sides = OpeningAndClosing }
        let contents = [ stretch 4 6 [ { band: 2, right: 20 } ] ]
        -- At width 37 the centered offset is 16. The content ends at
        -- 36, so the margin is one. Width 36 has the same offset.
        printedWidth wall contents `shouldEqual` Just (big 37)
  where
  w1 width = (width - 4) / 2 + 20 + 2 <= width
  w2 width = (width - 3) / 2 + 3 + 2 <= width
  w3 { first, last } = (first - 2) / 2 + 20 + 2 <= first + last
    && (last - 2) / 2 + 3 + 2 <= last
  candidates = do
    first ← Array.range 5 50
    last ← Array.range 5 50
    pure { first, last }
  order pair = [ pair.first + pair.last, pair.first, pair.last ]

upper ∷ Wall
upper =
  { sides: Closing
  , first: true
  , last: false
  , hair: fromInt 1
  , halfJoiner: fromInt 1
  , bandHeight: fromInt 4
  , height: fromInt 0
  }

lower ∷ Wall
lower = upper { first = false, last = true }

widths
  ∷ Wall → Array StretchContent → Array Clearance → Maybe (Array BigInt.BigInt)
widths wall contents rows = map (map _.width)
  (shortest (map _.stretch contents) (rows <> wallRows wall contents))

printedWidth ∷ Wall → Array StretchContent → Maybe BigInt.BigInt
printedWidth wall contents = map _.width (Array.head =<< solution)
  where
  solution = shortest (map _.stretch contents) (printedWallRows wall contents)

dividerRows ∷ Array Clearance
dividerRows =
  [ { first: Content 0, last: Boundary 1, bound: big 3 }
  , { first: Boundary 1, last: Content 1, bound: big 1 }
  ]

-- | Witness band 0 is the line's band, which Domain.Extent numbers -1.
stretch ∷ Int → Int → Array { band ∷ Int, right ∷ Int } → StretchContent
stretch = stretchFrom 0

stretchFrom
  ∷ Int → Int → Int → Array { band ∷ Int, right ∷ Int } → StretchContent
stretchFrom left span least bands =
  { stretch: Centered { span: big span, least: big least }
  , part: { fragment, words: Nothing, gaps: [], branches: [] }
  }
  where
  origin = Point { x: fromInt 0, y: fromInt 0 }
  shapes = map shape bands
  shape band = boxPolygon
    ( boxOf
        (Point { x: fromInt left, y: fromInt (band.band * 4 - 3) })
        (Point { x: fromInt band.right, y: fromInt (band.band * 4 - 1) })
    )
  fragment = unconnected
    { bounds: boxOf origin origin
    , anchors:
        { left: origin
        , right: origin
        , attachments: []
        , marked: { first: origin, last: origin }
        }
    , primitives: []
    , shapes
    , extent: extentOfShapes (fromInt 4) shapes
    , junctions: []
    , crossings: []
    }

big ∷ Int → BigInt.BigInt
big = BigInt.fromInt
