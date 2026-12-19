module Test.Domain.LineWidths (lineWidthsSpec) where

import Prelude hiding (between)

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Optimization.LineCoordinates (coordinates, clearanceRow)
import Domain.Optimization.LineWidths
  ( Stretch(..)
  , Location(..)
  , Clearance
  , Placement
  , shortest
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

lineWidthsSpec ∷ Spec Unit
lineWidthsSpec = describe "Shortest line, certified witnesses" do
  it "uses nonnegative coefficients for outgoing clearance rows" $ deferred \_ →
    do
      -- Width = span + left + right. Subtracting the content origin
      -- eliminates the left padding rather than giving it a negative
      -- coefficient. The centered-pair rows alone need signed entries.
      let positions = coordinates [ Centered { span: big 3, least: big 7 } ]
      map (Array.all (_ >= zero) <<< _.coefficients)
        (clearanceRow positions (before 0 1 5)) `shouldEqual` Just true
  it "E1: grows the verb when a deep subject phrase passes under it" $ deferred
    \_ → do
      -- Band maxima: first to verb 4, first to object 29, verb to
      -- object 3; content to its following divider 5, 4.
      widths
        ( shortest (Array.replicate 3 (centered 7))
            [ between 0 1 4
            , between 0 2 29
            , between 1 2 3
            , before 0 1 5
            , before 0 2 5
            , before 1 2 4
            , after 1 1 1
            , after 1 2 1
            , after 2 2 1
            ]
        ) `shouldEqual` Just (integers [ 9, 20, 8 ])
  it "far pair: keeps deep shapes two stretches apart clear" $ deferred \_ → do
    widths
      ( shortest (Array.replicate 4 (centered 6))
          [ between 0 2 21, between 2 3 21 ]
      )
      `shouldEqual` Just (integers [ 6, 6, 25, 16 ])
  it "fork: can move its apex beyond its minimum stub" $ deferred \_ → do
    shortest
      [ centered 6, Forked { stub: big 2, right: big 6, least: big 7 } ]
      [ between 0 1 21, after 1 1 1 ] `shouldEqual`
      Just
        [ { width: big 6, offset: big 3 }
        , { width: big 24, offset: big 18 }
        ]
  it "line A: resolves equal totals by widths from the left" $ deferred \_ → do
    widths
      ( shortest (Array.replicate 3 (centered 2))
          [ between 0 2 21 ]
      )
      `shouldEqual` Just (integers [ 2, 19, 2 ])
  it "minimizes the fork offset after its width is fixed" $ deferred \_ → do
    -- Width 12 leaves offsets 2 through 6. A clearance of 3 from
    -- the left selects the least feasible offset, 3.
    shortest [ Forked { stub: big 2, right: big 6, least: big 12 } ]
      [ after 0 0 3 ] `shouldEqual`
      Just [ { width: big 12, offset: big 3 } ]
  it "allows a fork exactly at its stub" $ deferred \_ → do
    shortest [ Forked { stub: big 2, right: big 6, least: big 7 } ]
      [ after 0 0 2 ] `shouldEqual`
      Just [ { width: big 8, offset: big 2 } ]
  it "centers advances of either parity with the specified integer distance" $
    deferred \_ → do
      shortest [ Centered { span: big 3, least: big 7 } ] []
        `shouldEqual` Just [ { width: big 7, offset: big 2 } ]
      shortest [ Centered { span: big 4, least: big 7 } ] []
        `shouldEqual` Just [ { width: big 7, offset: big 1 } ]
  it "meets each boundary clearance exactly when it alone binds" $ deferred \_ →
    do
      -- With zero span, the floor of half the width is the left
      -- clearance, while the ceiling is the right clearance.
      shortest [ centered 0 ] [ after 0 0 1 ]
        `shouldEqual` Just [ { width: big 2, offset: big 1 } ]
      shortest [ centered 0 ] [ before 0 1 1 ]
        `shouldEqual` Just [ { width: big 1, offset: zero } ]

widths ∷ Maybe (Array Placement) → Maybe (Array BigInt)
widths = map (map _.width)

centered ∷ Int → Stretch
centered least = Centered { span: zero, least: big least }

between ∷ Int → Int → Int → Clearance
between first last bound = clearance (Content first) (Content last) bound

before ∷ Int → Int → Int → Clearance
before first last bound = clearance (Content first) (Boundary last) bound

after ∷ Int → Int → Int → Clearance
after first last bound = clearance (Boundary first) (Content last) bound

clearance ∷ Location → Location → Int → Clearance
clearance first last bound = { first, last, bound: big bound }

big ∷ Int → BigInt
big = BigInt.fromInt

integers ∷ Array Int → Array BigInt
integers = map big
