-- | Where a compound appositive stands (P2-T05b rulings 3 and 4), with
-- | the fixtures' settings and the fixed metric (an em / 16 of 100, bands
-- | of 400):
-- |
-- | - every attachment of the appositive, shared or on a conjunct, lies
-- |   strictly between the chords, a shared phrase with a deep object
-- |   among them, whose words hang below the curves;
-- | - after a narrow and a wide noun branch, the attachment stays
-- |   centered under the noun and the appositive moves right relative
-- |   to that noun by what Kennedy's fit needs: its shapes fit
-- |   after the noun's an em / 16 apart in every band both occupy, and
-- |   one unit further left they would not, recomputed from the drawing's
-- |   own shapes.
module Test.Features.LayoutCompoundAppositivePlaces
  ( layoutCompoundAppositivePlacesSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, note)
import Data.Foldable (foldl, minimum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Extent (Extent, extentOf, fit, merge, noExtent, shiftExtent)
import Domain.Grammar (Analysis)
import Domain.Grammar.Modifier as Modifier
import Domain.Geometry (Units, fromInt)
import Domain.Primitive (Curve, Drawing, Pattern(..), strokePattern)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Analyses (adjective, analysisOf, clauseOf, phrase, verb)
import Test.AppositiveAnalyses (bare, compoundOf, withCompound)
import Test.CompoundAppositiveReading
  ( chordX
  , conjunctHeights
  , curvesIn
  , openingApexAt
  , attachmentsAt
  )
import Test.Compounds (conjunction)
import Test.CurveShapes (curveEnvelope)
import Test.Deferred (deferred)
import Test.DrawingShapes
  ( cornerOf
  , labelOf
  , placedJoin
  , placedStroke
  , placedText
  , segmentsOf
  )
import Test.ForkReading (labelNamed, xOf, yOf)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.Overlap (Polygon)
import Test.PhraseAnalyses (onNoun, prepPhrase)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCompoundAppositivePlacesSpec ∷ Spec Unit
layoutCompoundAppositivePlacesSpec =
  describe "Features.Layout, where a compound appositive stands" do
    it "holds every attachment strictly between the chords" $ deferred \_ →
      map enclosed (firstDrawing enclosing) `shouldEqual` pure
        { attachments: 3, between: true, wordsBelow: true }
    it "moves right past a wide noun branch by what the fit needs" $ deferred
      \_ →
        map placedPair
          ( pairOf <$> firstDrawing (beside "x")
              <*> firstDrawing (beside "xxxxxxxxxx")
          )
          `shouldEqual` pure
            { nounCentered: true
            , movedRight: true
            , tight: [ Just zero', Just one' ]
            }
  where
  zero' = fromInt 0
  one' = fromInt 1
  pairOf narrow wide = { narrow, wide }
  aAndB conjunctModifiers shared = compoundOf
    { head: (bare "a").head, modifiers: conjunctModifiers }
    (NonEmptyArray.singleton (conjunction "and" (bare "b")))
    shared
  enclosing = analysisOf "n the m a and b of c of d v." []
    ( clauseOf
        ( withCompound
            ( aAndB [ adjective "m" ]
                [ Modifier.Article "the"
                , onNoun (prepPhrase "of" deep)
                ]
            )
            (phrase "n" [])
        )
        (verb "v" [])
        Nothing
        []
    )
  deep = phrase "c" [ onNoun (prepPhrase "of" (phrase "d" [])) ]
  beside word = analysisOf (word <> " n a and b v.") []
    ( clauseOf (withCompound (aAndB [] []) (phrase "n" [ adjective word ]))
        (verb "v" [])
        Nothing
        []
    )

firstDrawing ∷ Analysis → Either String Drawing
firstDrawing analysis = drawn fixtureSettings analysis >>= firstOf
  where
  firstOf drawings = note "no drawing" (Array.head drawings)

-- | How many attachments hang from the carrier and the conjunct lines,
-- | whether each lies strictly between the chords, and whether "d", the
-- | deep object's word, stands below the curves.
enclosed
  ∷ Drawing → { attachments ∷ Int, between ∷ Boolean, wordsBelow ∷ Boolean }
enclosed drawing = case curvesIn drawing, conjunctHeights zero drawing of
  [ opening, closing ], Just lines → enclosedBy drawing opening closing lines
  _, _ → { attachments: 0, between: false, wordsBelow: false }

enclosedBy
  ∷ Drawing
  → Curve
  → Curve
  → { top ∷ BigInt, bottom ∷ BigInt }
  → { attachments ∷ Int, between ∷ Boolean, wordsBelow ∷ Boolean }
enclosedBy drawing opening closing lines =
  { attachments: Array.length found
  , between: Array.all strictlyBetween found
  , wordsBelow: maybe false below (labelNamed "d" drawing)
  }
  where
  apexes = Array.fromFoldable (openingApexAt zero drawing)
  found = attachmentsAt (fromInt 75) [ zero, lines.top, lines.bottom ] apexes
    drawing
  strictlyBetween x = chordX opening < x && x < chordX closing
  below label = yOf label.start > yOf opening.to

-- | Whether the noun's attachment stays at the center of its 960-unit
-- | word, whether "(" moved right relative to the noun past the wide
-- | branch, and Kennedy's fit of the wide drawing's
-- | appositive after its noun where it stands and one unit left.
placedPair
  ∷ { narrow ∷ Drawing, wide ∷ Drawing }
  → { nounCentered ∷ Boolean
    , movedRight ∷ Boolean
    , tight ∷ Array (Maybe Units)
    }
placedPair pair =
  { nounCentered: centered pair.narrow == Just (BigInt.fromInt 480)
      && centered pair.wide == Just (BigInt.fromInt 480)
  , movedRight: openingOf pair.wide > openingOf pair.narrow
  , tight: map (fitMoved (groupsOf pair.wide)) [ 0, -1 ]
  }
  where
  startOf label = xOf label.start
  nounStart drawing = startOf <$> labelNamed "n" drawing
  openingOf drawing = sub <$> map chordX (Array.head (curvesIn drawing))
    <*> nounStart drawing
  centered drawing = sub <$> Array.head (nounAttachments drawing)
    <*> nounStart drawing
  nounAttachments drawing = attachmentsAt (fromInt 75) [ zero ]
    (Array.fromFoldable (openingApexAt zero drawing))
    drawing
  fitMoved groups moved = fit (fromInt 100) groups.noun
    (shiftExtent (fromInt moved) groups.appositive)

-- | The extents, in bands of 400, of the noun's shapes and of the
-- | appositive's: every label but the verb's and every stroke but the
-- | baseline and the divider, the appositive's from the leftmost point
-- | of "(" on.
groupsOf ∷ Drawing → { noun ∷ Extent, appositive ∷ Extent }
groupsOf drawing =
  { noun: extentOfAll (Array.filter (not <<< fromCurve) shapes)
  , appositive: extentOfAll (Array.filter fromCurve shapes)
  }
  where
  curves = map curveEnvelope (curvesIn drawing)
  start = fromMaybe zero (minimum (map _.x (Array.concat curves)))
  fromCurve polygon = maybe false (_ >= start) (minimum (map _.x polygon))
  shapes = curves <> Array.concatMap shapesOf drawing.primitives
  shapesOf primitive = strokeShapes primitive <> joinShapes primitive
    <> labelShapes primitive
  strokeShapes primitive = Array.mapMaybe (_.polygon <<< placedStroke)
    (Array.filter drawnOff (segmentsOf primitive))
  joinShapes primitive = Array.mapMaybe (_.polygon <<< placedJoin)
    (Array.fromFoldable (cornerOf primitive))
  drawnOff segment = not (yOf segment.from == zero && yOf segment.to == zero)
    && not (xOf segment.from == xOf segment.to && solid segment)
  solid segment = strokePattern segment.stroke == Solid
  labelShapes primitive = Array.mapMaybe ownLabel
    (Array.fromFoldable (labelOf primitive))
  ownLabel label
    | label.text == "v" = Nothing
    | otherwise = polygonOf label
  polygonOf label = (placedText referenceMetrics label).polygon

extentOfAll ∷ Array Polygon → Extent
extentOfAll polygons = foldl merge noExtent
  (map (extentOf (fromInt 400)) polygons)
