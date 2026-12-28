-- | Coordinated modifiers laid out (P2-T04b rulings 2 to 4), with the fixed
-- | metric and the fixtures' settings, worked by hand
-- | (`Test.Features.LayoutCoordinatedSpacing` works the spacing): C12's
-- | three slants side by side, one dashed line from "mental"'s slant to
-- | "muscular"'s, "x" and "and" standing on it in their gaps, the last
-- | slant one stroke from the line through it, "The" hung outside it
-- | (G4b); C14's two phrases side by side, "land"'s horizontal
-- | below "of"'s slant, which it clears; and a phrase's horizontal
-- | running on under its object's coordination. What the dashed lines
-- | cross is checked in `Test.Features.LayoutCoordinatedCrossings`.
module Test.Features.LayoutCoordinated (layoutCoordinatedSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either, note)
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Diagram (Role(..))
import Domain.Geometry as Geometry
import Domain.Grammar (Analysis)
import Domain.Primitive
  ( Drawing
  , Pattern(..)
  , Primitive
  , Segment
  , Stroke
  , mkStroke
  )
import Effect.Aff (Aff)
import JS.BigInt as BigInt
import Test.Analyses (adjective, analysisOf, clauseOf, phrase, verb)
import Test.Compounds (conjunction, understood)
import Test.CoordinatedAnalyses
  ( heroOfTheBook
  , mentalMoralMuscular
  , nounsCoordinated
  )
import Test.CoordinatedDrawings
  ( dividerAt
  , firstConjunct
  , phrasesOf
  , reachOf
  )
import Test.CoordinationChecks (dashedLines)
import Test.Deferred (deferred)
import Test.DescendersLayout (hangingXs)
import Test.Features.LayoutCoordinatedLast (layoutCoordinatedLastSpec)
import Test.Generators (at)
import Test.LayoutFixtures
  ( checkedStyle
  , drawn
  , fixtureSettings
  , level
  , line
  , slanted
  )
import Test.LayoutDiagrams (segmentsOf)
import Features.Layout.SlantSpacing (SlantWord(..), Support(..), wordOffset)
import Test.PhraseAnalyses (onVerb, prepPhrase)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Strokes = { light ∷ Stroke, dashed ∷ Stroke }

layoutCoordinatedSpec ∷ Spec Unit
layoutCoordinatedSpec = describe "Features.Layout, coordinated modifiers" do
  it "draws C12's adjectives side by side under one dashed line" do
    withDrawing mentalMoralMuscular \strokes drawing → do
      let
        p = firstConjunct drawing
        upper x = line strokes.light x 0 (x + 1056) 1792
      (p >= 400 + 1951) `shouldEqual` true
      -- Both gaps 980 + 2880 + 0 = 3860, the room "and" needs; "x" needs
      -- 980 + 960 + 0 and stands in the middle of the 1920 left over.
      map (present drawing)
        [ upper p
        , upper (p + 3860)
        , level "x" (p + 980 + 960) 1392
        , level "and" (p + 3860 + 980) 1392
        ]
        `shouldEqual` [ true, true, true, true ]
      map (_ > p + 7720) (dividerAt drawing) `shouldEqual` Just true
      dashedLines drawing
        `shouldEqual` [ dashedAt strokes (p + 1034) (p + 7720 + 1035) ]
  it "draws C12's last slant from the line as one stroke through the dash" do
    withDrawing mentalMoralMuscular \_ drawing → do
      let p = firstConjunct drawing
      map (\slant → slant.from) (lastSlantFrom (p + 7720) drawing)
        `shouldEqual` Just (at (p + 7720) 0)
      map (reachesBelow 1793) (lastSlantFrom (p + 7720) drawing)
        `shouldEqual` Just true
  it "hangs C12's first conjunct from the dashed line as it would alone" do
    withDrawing mentalMoralMuscular \strokes drawing → do
      let p = firstConjunct drawing
      -- The dashed line's lower edge, 1755 + 38, lies 1 below the
      -- lattice point (1056, 1792) the conjunct hangs from.
      either fail
        ( \offset →
            map (present drawing)
              [ slanted "mental" (p + 1056 + offset.x) (1792 + offset.y) ]
              `shouldEqual` [ true ]
        )
        (underDash unit)
      map (_.stroke) (slantFrom (at (p + 1056) 1792) drawing)
        `shouldEqual` Just strokes.light
      -- The first attachment moves with the group; the word still
      -- starts (924, 853) from its slant's attachment.
      let article = Array.head (hangingXs drawing) >>= BigInt.toInt
      map (\start → present drawing (slanted "The" (start + 924) 853))
        article `shouldEqual` Just true
  it "draws C14's phrases side by side, \"land\" clear below \"of\"" do
    withDrawing heroOfTheBook \_ drawing →
      phrasesOf drawing `shouldEqual` Just
        { uppers: 2
        , gap: 3860
        , clear: true
        , belowFoot: true
        , belowSecond: true
        }
  it "runs a phrase's horizontal on past its object's last slant" do
    withDrawing softWarmAndDry \_ drawing →
      reachOf "mats" drawing `shouldEqual` Just true
  layoutCoordinatedLastSpec

-- | The analysis's one drawing with the fixed metric, and the strokes,
-- | laid out when the test runs.
withDrawing ∷ Analysis → (Strokes → Drawing → Aff Unit) → Aff Unit
withDrawing analysis check = deferred checked
  where
  checked _ = case strokesAndDrawing analysis of
    Right { strokes, drawing } → check strokes drawing
    Left reason → fail reason

-- | The analysis's one drawing with the fixed metric, and the strokes.
strokesAndDrawing
  ∷ Analysis → Either String { strokes ∷ Strokes, drawing ∷ Drawing }
strokesAndDrawing analysis = do
  light ← note "light" (mkStroke (Geometry.fromInt 75) Solid)
  dashed ← note "dashed"
    ( mkStroke (Geometry.fromInt 75)
        (Dashed { on: Geometry.fromInt 650, off: Geometry.fromInt 303 })
    )
  drawings ← drawn fixtureSettings analysis
  drawing ← note "not one drawing" (onlyOne drawings)
  pure { strokes: { light, dashed }, drawing }

-- | "Cats sleep on soft, warm, and dry mats.": coordinated adjectives on
-- | a phrase's object, whose line is the phrase's horizontal.
softWarmAndDry ∷ Analysis
softWarmAndDry = analysisOf "Cats sleep on soft, warm, and dry mats." []
  (clauseOf (phrase "Cats" []) (verb "sleep" []) Nothing [ onMats ])
  where
  onMats = onVerb (prepPhrase "on" (phrase "mats" [ coordinated ]))
  coordinated = nounsCoordinated (adjective "soft") gaps
  gaps = NonEmptyArray.cons' (understood "and" (adjective "warm"))
    [ conjunction "and" (adjective "dry") ]

-- | Where today's rule starts a modifier's word on a slant hanging under
-- | a dash whose lower edge lies 1 below the slant's top
-- | (`Features.Layout.SlantSpacing`, `wordOffset`), in the fixtures'
-- | style.
underDash ∷ Unit → Either String { x ∷ Int, y ∷ Int }
underDash _ = do
  style ← checkedStyle fixtureSettings
  let
    Geometry.Offset offset = wordOffset style Secondary
      (UnderDash (Geometry.fromInt 1))
      ModifierWord
  x ← note "x" (BigInt.toInt (Geometry.toBigInt offset.x))
  y ← note "y" (BigInt.toInt (Geometry.toBigInt offset.y))
  pure { x, y }

-- | The slant stroke along (33, 56) that starts at the point, if one does.
slantFrom ∷ Geometry.Point → Drawing → Maybe Segment
slantFrom point drawing = Array.find startsThere (segmentsOf drawing)
  where
  startsThere segment = segment.from == point && alongSlant segment

-- | The slant stroke along (33, 56) that leaves the line at x.
lastSlantFrom ∷ Int → Drawing → Maybe Segment
lastSlantFrom x = slantFrom (at x 0)

-- | Whether the stroke ends at or below the depth given.
reachesBelow ∷ Int → Segment → Boolean
reachesBelow depth segment = whole point.y >= depth
  where
  Geometry.Point point = segment.to

-- | Whether the stroke runs down along (33, 56).
alongSlant ∷ Segment → Boolean
alongSlant segment = 56 * run.x == 33 * run.y && run.x > 0
  where
  Geometry.Point from = segment.from
  Geometry.Point to = segment.to
  run =
    { x: whole to.x - whole from.x, y: whole to.y - whole from.y }

whole ∷ Geometry.Units → Int
whole units = fromMaybe 0 (BigInt.toInt (Geometry.toBigInt units))

-- | The one item, if there is exactly one.
onlyOne ∷ ∀ a. Array a → Maybe a
onlyOne items = case items of
  [ item ] → Just item
  _ → Nothing

-- | The dashed line at C12's depth, 75 + 1680 below the line's center,
-- | from one x to another.
dashedAt ∷ Strokes → Int → Int → Segment
dashedAt strokes from to =
  { from: at from 1755, to: at to 1755, stroke: strokes.dashed }

present ∷ Drawing → Primitive → Boolean
present drawing primitive = Array.elem primitive drawing.primitives
