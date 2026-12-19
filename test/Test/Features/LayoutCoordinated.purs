-- | Coordinated modifiers laid out (P2-T04b rulings 2 to 4), with the fixed
-- | metric and the fixtures' settings, worked by hand
-- | (`Test.Features.LayoutCoordinatedSpacing` works the spacing): C12's
-- | three slants side by side, one dashed line from "mental"'s slant to
-- | "muscular"'s, "(and)" and "and" above it in their gaps, "The" hung
-- | outside it; C14's two phrases side by side, "land"'s horizontal
-- | below "of"'s slant, which it clears; and a phrase's horizontal
-- | running on under its object's coordination. What the dashed lines
-- | cross is checked in `Test.Features.LayoutCoordinatedCrossings`.
module Test.Features.LayoutCoordinated (layoutCoordinatedSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), note)
import Data.Maybe (Maybe(..))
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
import Test.Generators (at)
import Test.LayoutFixtures (drawn, fixtureSettings, level, line, slanted)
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
        upper x = line strokes.light x 0 (x + 1287) 2184
      (p >= 400 + 1951) `shouldEqual` true
      map (present drawing)
        [ upper p
        , upper (p + 6063)
        , upper (p + 10206)
        , level "(and)" (p + 1339) 1680
        , level "and" (p + 7402) 1680
        ]
        `shouldEqual` [ true, true, true, true, true ]
      map (_ > p + 10206) (dividerAt drawing) `shouldEqual` Just true
      dashedLines drawing
        `shouldEqual` [ dashedAt strokes (p + 1259) (p + 11466) ]
  it "hangs C12's first conjunct from the dashed line as it would alone" do
    withDrawing mentalMoralMuscular \strokes drawing → do
      let p = firstConjunct drawing
      map (present drawing)
        [ slanted "mental" (p + 2178) 2981
        , line strokes.light (p + 1287) 2184 (p + 5016) 8512
        ]
        `shouldEqual` [ true, true ]
      -- The first attachment moves with the group; the word still
      -- starts (924, 853) from its slant's attachment.
      let article = Array.head (hangingXs drawing) >>= BigInt.toInt
      map (\start → present drawing (slanted "The" (start + 924) 853))
        article `shouldEqual` Just true
  it "draws C14's phrases side by side, \"land\" clear below \"of\"" do
    withDrawing heroOfTheBook \_ drawing →
      phrasesOf drawing `shouldEqual` Just
        { uppers: 2
        , gap: 4143
        , clear: true
        , belowFoot: true
        , belowSecond: true
        }
  it "runs a phrase's horizontal on past its object's last slant" do
    withDrawing softWarmAndDry \_ drawing →
      reachOf "mats" drawing `shouldEqual` Just true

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

-- | The one item, if there is exactly one.
onlyOne ∷ ∀ a. Array a → Maybe a
onlyOne items = case items of
  [ item ] → Just item
  _ → Nothing

-- | The dashed line at C12's depth, from one x to another.
dashedAt ∷ Strokes → Int → Int → Segment
dashedAt strokes from to =
  { from: at from 2138, to: at to 2138, stroke: strokes.dashed }

present ∷ Drawing → Primitive → Boolean
present drawing primitive = Array.elem primitive drawing.primitives
