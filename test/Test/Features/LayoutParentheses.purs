-- | The large parentheses of a compound appositive (P2-T05b ruling 3),
-- | with the fixtures' settings and the fixed metric: an em of 1600, so
-- | an em / 4 of 400; a word padding of 400; a text gap of 400; an ascent
-- | of 1280; the light stroke 75 wide. Each is one curve with an upright
-- | chord, "(" bulging left and ")" right by a fifth of the chord's
-- | length rounded half up, the control point level with the chord's
-- | midpoint rounded down.
module Test.Features.LayoutParentheses (layoutParenthesesSpec) where

import Prelude

import Data.Either (Either, note)
import Data.Maybe (Maybe(..))
import Domain.Geometry (Point, fromInt)
import Domain.Primitive (Curve, Pattern(..), mkStroke)
import Features.Layout.ForkOutline (Outline)
import Features.Layout.Parentheses
  ( Bracket(..)
  , Chord
  , chordsOf
  , parenthesis
  )
import Test.Deferred (deferred)
import Test.Generators (at)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutParenthesesSpec ∷ Spec Unit
layoutParenthesesSpec =
  describe "Features.Layout, a compound appositive's parentheses" do
    it "bulges \"(\" left by a fifth of an odd chord, rounded half up"
      $ deferred \_ →
          -- 1003 / 5 = 200.6, so 201; the midpoint 1003 / 2 rounds to 501.
          drawnAs LeftParenthesis (chord 1000 0 1003)
            `shouldEqual` light (at 1000 0) (at 799 501) (at 1000 1003)
    it "bulges \")\" right by a fifth rounded, level with the midpoint"
      $ deferred \_ →
          -- 1002 / 5 = 200.4, so 200; -1002 / 2 is -501 exactly.
          drawnAs RightParenthesis (chord 1000 (-1002) 0)
            `shouldEqual` light (at 1000 (-1002)) (at 1200 (-501)) (at 1000 0)
    it "rounds a negative odd midpoint down, not toward zero" $ deferred \_ →
      -- -1003 / 2 = -501.5, so -502.
      drawnAs LeftParenthesis (chord 0 (-1003) 0)
        `shouldEqual` light (at 0 (-1003)) (at (-201) (-502)) (at 0 0)
    it "stands the chords as the ruling places them" $ deferred \_ →
      -- The top line at -1000: its words' box tops at -1000 - 363 - 1280
      -- = -2643 (the light center gap is 400 - 75 + 38). The chord
      -- stands 400 above, at -3043; the bottom line at
      -- 1000, the chord 400 below, at 1400. "(" the padding before the
      -- first shared attachment, 200; ")" the padding after the
      -- attachment at 3200, past both lines' ends.
      chordsFor shared `shouldEqual` pure
        ( Just
            { opening: chord (-200) (-3043) 1400
            , closing: chord 3600 (-3043) 1400
            }
        )
    it "stands \"(\" before the opening apex, \")\" after the closing one"
      $ deferred \_ →
          chordsFor unshared `shouldEqual` pure
            ( Just
                { opening: chord 100 (-3043) 1400
                , closing: chord 4400 (-3043) 1400
                }
            )

-- | The parenthesis drawn with the fixtures' style.
drawnAs ∷ Bracket → Chord → Either String Curve
drawnAs bracket found = drawWith <$> checkedStyle fixtureSettings
  where
  drawWith style = parenthesis style bracket found

-- | The chords for the outline, with the fixtures' style.
chordsFor
  ∷ Outline → Either String (Maybe { opening ∷ Chord, closing ∷ Chord })
chordsFor outline = chordsWith <$> checkedStyle fixtureSettings
  where
  chordsWith style = chordsOf style outline

chord ∷ Int → Int → Int → Chord
chord x top bottom = { x: fromInt x, top: fromInt top, bottom: fromInt bottom }

-- | A curve in the light stroke.
light ∷ Point → Point → Point → Either String Curve
light from control to = note "no stroke"
  (curveWith <$> mkStroke (fromInt 75) Solid)
  where
  curveWith stroke = { from, control, to, stroke }

-- | Two lines, an attachment past both their ends and a first shared
-- | attachment, opening only.
shared ∷ Outline
shared =
  { lines:
      [ { y: fromInt (-1000), end: fromInt 3000 }
      , { y: fromInt 1000, end: fromInt 2500 }
      ]
  , attachments: [ fromInt 1200, fromInt 3200 ]
  , opening: Just (fromInt 600)
  , closing: Nothing
  , firstShared: Just (fromInt 200)
  }

-- | The same lines with no shared attachment, and a closing apex past
-- | everything.
unshared ∷ Outline
unshared = shared
  { attachments = [ fromInt 1200 ]
  , opening = Just (fromInt 500)
  , closing = Just (fromInt 4000)
  , firstShared = Nothing
  }
