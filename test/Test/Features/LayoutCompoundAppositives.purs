-- | A compound appositive's line and parentheses (P2-T05b rulings 3 and
-- | 4), read from the drawing's stroke end points alone, with the
-- | fixtures' settings and the fixed metric (an em / 4 of 400, a text gap
-- | of 400, an ascent of 1280):
-- |
-- | - at the end of a line, C23's "wicks", nothing is drawn past the
-- |   conjunct lines but ")", and the line ends at the opening apex;
-- | - on a subject, no stroke runs between the apexes, and the line runs
-- |   on from the closing apex, through ")", to the divider;
-- | - on a phrase's object, the phrase's horizontal ends at the opening
-- |   apex;
-- | - each has two curves, "(" bulging left and ")" right, each chord
-- |   from an em / 4 above the top conjunct's words to an em / 4 below
-- |   the bottom conjunct's line, bulging a fifth of its length.
module Test.Features.LayoutCompoundAppositives
  ( layoutCompoundAppositivesSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, note)
import Data.Maybe (Maybe(..), maybe)
import Domain.Grammar (Analysis)
import Domain.Grammar.Modifier as Modifier
import Domain.Primitive (Curve, Drawing)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Analyses (analysisOf, clauseOf, phrase, verb)
import Test.AppositiveAnalyses (bare, compoundOf, lampOfLife, withCompound)
import Test.CompoundAppositiveReading
  ( chordX
  , closingApexAt
  , conjunctHeights
  , curvesIn
  , levelPiecesAt
  , openingApexAt
  , rightmostStrokeEnd
  )
import Test.Compounds (conjunction)
import Test.Deferred (deferred)
import Test.ForkReading (crossingUprights, xOf, yOf)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.LayoutLegChecks (labelNamed)
import Test.PhraseAnalyses (onVerb, prepPhrase)
import Test.PhraseChecks (horizontalOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCompoundAppositivesSpec ∷ Spec Unit
layoutCompoundAppositivesSpec =
  describe "Features.Layout, a compound appositive's line" do
    it "ends C23's line at the opening apex, nothing past the lines but \")\""
      $ deferred \_ →
          map endOfLine (firstDrawing lampOfLife) `shouldEqual` pure
            { lineEnd: true, closingPast: true }
    it "leaves no stroke between a subject's apexes, running on past \")\""
      $ deferred \_ →
          map midLine (firstDrawing subjectCase) `shouldEqual` pure
            { between: [], resumed: true, closingBetween: true }
    it "ends a phrase's horizontal at its object's opening apex" $ deferred \_ →
      map horizontalEnd (firstDrawing phraseCase) `shouldEqual` pure true
    it "draws two curves, \"(\" bulging left and \")\" right, as computed"
      $ deferred \_ → do
          map parentheses (firstDrawing lampOfLife)
            `shouldEqual` pure [ true, true ]
          map parentheses (firstDrawing subjectCase)
            `shouldEqual` pure [ true, true ]
    it "stands C23's \"(\" the padding before the apex, \")\" past the lines"
      $ deferred \_ →
          map chordsBeside (firstDrawing lampOfLife) `shouldEqual` pure
            { opening: true, closing: true }
  where
  aAndB shared = compoundOf (bare "a")
    (NonEmptyArray.singleton (conjunction "and" (bare "b")))
    shared
  subjectCase = analysisOf "Love the a and b conquers." []
    ( clauseOf
        (withCompound (aAndB [ Modifier.Article "the" ]) (phrase "Love" []))
        (verb "conquers" [])
        Nothing
        []
    )
  phraseCase = analysisOf "Love conquers in x a and b." []
    ( clauseOf (phrase "Love" []) (verb "conquers" []) Nothing
        [ onVerb (prepPhrase "in" (withCompound (aAndB []) (phrase "x" []))) ]
    )

-- | The first drawing of the analysis, with the fixtures' settings.
firstDrawing ∷ Analysis → Either String Drawing
firstDrawing analysis = drawn fixtureSettings analysis >>= firstOf
  where
  firstOf drawings = note "no drawing" (Array.head drawings)

-- | Whether the baseline ends at the opening apex, and ")" stands past
-- | every straight stroke.
endOfLine ∷ Drawing → { lineEnd ∷ Boolean, closingPast ∷ Boolean }
endOfLine drawing =
  { lineEnd: lineEnd == Just true
  , closingPast: Just true == ado
      closing ← Array.last (curvesIn drawing)
      farthest ← rightmostStrokeEnd drawing
      in chordX closing > farthest
  }
  where
  lineEnd = do
    word ← labelNamed "wicks" drawing
    carrier ← Array.find (under (xOf word.start)) (levelPiecesAt zero drawing)
    apex ← openingApexAt zero drawing
    pure (carrier.to == apex)
  under x piece = piece.from <= x && x <= piece.to

-- | The baseline's pieces between the apexes, whether one runs from the
-- | closing apex through the divider, on into the predicate, and whether
-- | ")" stands between the closing apex and the divider.
midLine
  ∷ Drawing
  → { between ∷ Array { from ∷ BigInt, to ∷ BigInt }
    , resumed ∷ Boolean
    , closingBetween ∷ Boolean
    }
midLine drawing = case openingApexAt zero drawing, closingApexAt zero drawing of
  Just opening, Just closing → betweenApexes drawing opening closing
  _, _ →
    { between: levelPiecesAt zero drawing
    , resumed: false
    , closingBetween: false
    }

betweenApexes
  ∷ Drawing
  → BigInt
  → BigInt
  → { between ∷ Array { from ∷ BigInt, to ∷ BigInt }
    , resumed ∷ Boolean
    , closingBetween ∷ Boolean
    }
betweenApexes drawing opening closing =
  { between: Array.filter inside pieces
  , resumed: Array.any resumes pieces
  , closingBetween: Array.any standsBetween closingChord
  }
  where
  pieces = levelPiecesAt zero drawing
  divider = xOf <<< _.from <$> Array.head (crossingUprights drawing)
  inside piece = piece.to > opening && piece.from < closing
  resumes piece = piece.from == closing
    && Just true == map (piece.to >= _) divider
  closingChord = map chordX (Array.drop 1 (curvesIn drawing))
  standsBetween x = x > closing && Just true == map (x < _) divider

-- | Whether the phrase's horizontal ends at the opening apex on it.
horizontalEnd ∷ Drawing → Boolean
horizontalEnd drawing = maybe false endsAtApex horizontal
  where
  horizontal = labelNamed "in" drawing
    >>= horizontalOf fixtureSettings.textGap drawing
  endsAtApex line = openingApexAt (yOf line.from) drawing == Just (xOf line.to)

-- | For each of the drawing's curves, whether it is as ruling 3 computes
-- | it from the conjunct lines read from the drawing, "(" first.
parentheses ∷ Drawing → Array Boolean
parentheses drawing = case curvesIn drawing, conjunctHeights zero drawing of
  [ opening, closing ], Just lines → bothShaped lines opening closing
  curves, _ → map (const false) curves

bothShaped
  ∷ { top ∷ BigInt, bottom ∷ BigInt } → Curve → Curve → Array Boolean
bothShaped lines opening closing =
  [ shaped (negate one) lines opening, shaped one lines closing ]

-- | Whether "(" stands the padding, 400, before the opening apex, and
-- | ")" the padding past the farthest stroke, the conjunct lines' ends.
chordsBeside ∷ Drawing → { opening ∷ Boolean, closing ∷ Boolean }
chordsBeside drawing = case curvesIn drawing of
  [ opening, closing ] → besideWith drawing opening closing
  _ → { opening: false, closing: false }

besideWith
  ∷ Drawing → Curve → Curve → { opening ∷ Boolean, closing ∷ Boolean }
besideWith drawing opening closing =
  { opening: Just (chordX opening + padding) == openingApexAt zero drawing
  , closing: Just (chordX closing - padding) == rightmostStrokeEnd drawing
  }
  where
  padding = BigInt.fromInt 400

-- | Whether the curve's chord stands upright from an em / 4 above the
-- | top line's words to an em / 4 below the bottom line, its control
-- | point level with the midpoint rounded down and a fifth of the chord
-- | to the side given, rounded half up.
shaped ∷ BigInt → { top ∷ BigInt, bottom ∷ BigInt } → Curve → Boolean
shaped side lines curve = xOf curve.from == xOf curve.to
  && yOf curve.from == top
  && yOf curve.to == bottom
  && yOf curve.control == floorHalf (top + bottom)
  && xOf curve.control == xOf curve.from + side * fifth (bottom - top)
  where
  -- Light center gap: the fixed 400 from primary, less 75, plus 38.
  top = lines.top - BigInt.fromInt (363 + 1280 + 400)
  bottom = lines.bottom + BigInt.fromInt 400
  floorHalf value = value / BigInt.fromInt 2
  fifth length = (BigInt.fromInt 2 * length + BigInt.fromInt 5)
    / BigInt.fromInt 10
