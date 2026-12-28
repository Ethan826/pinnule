-- | A joined group that is a subject's last modifier takes the close
-- | line (G4c; G4b step 3), in EB Garamond and the reference settings:
-- | C12 with "nerves" for "powers", whose divider stands close beside its
-- | last slant (G4b claims). Its last word starts at the lowered start,
-- | which differs from the ordinary one there, and "mental" where the
-- | dashed line puts it: the lattice point at or below the line, then
-- | today's start under a dash whose lower edge lies the given distance
-- | below that point. "mental" is read from the line through the stroke
-- | above it.
module Test.Features.LayoutCoordinatedClose
  ( layoutCoordinatedCloseSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, either, note)
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Diagram (Role(..))
import Domain.Geometry (Offset(..), Point(..), Units, fromInt, toBigInt)
import Domain.Grammar (Analysis)
import Features.Layout.CoordinationSpacing
  ( hangingSteps
  , lineDepth
  , marginsOf
  )
import Features.Layout.SlantSpacing (SlantWord(..), Support(..), wordOffset)
import Features.Layout.Style (Style)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Analyses (adjective, analysisOf, clauseOf, phrase, verb)
import Test.Compounds (conjunction, understood)
import Test.CoordinatedAnalyses (nounsCoordinated)
import Test.CoordinationLayout (checkedAll)
import Test.Deferred (deferred)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.PhraseAnalyses (onVerb, prepPhrase, the)
import Test.Spec (Spec, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Vector = { x ∷ BigInt, y ∷ BigInt }

-- | Where C12's last and first words start from their slants' tops, and
-- | whether the lowered start differs from the ordinary one.
type Close = { last ∷ Vector, first ∷ Vector, lowered ∷ Boolean }

layoutCoordinatedCloseSpec ∷ Spec Unit
layoutCoordinatedCloseSpec =
  it "lowers the last word beside a close divider, and that word alone" $
    deferred \_ → withGaramond (garamondSettings unit) \_ style →
      either fail (_ `shouldEqual` closeExpected style) (closeFound style)

-- | The word offsets the close line gives C12 with "nerves".
closeExpected ∷ Style → Close
closeExpected style =
  { last: vectorOf
      ( wordOffset style Secondary (BesideDivider Primary)
          ModifierWord
      )
  , first: hanging + vectorOf
      (wordOffset style Secondary (UnderDash edge) ModifierWord)
  , lowered: true
  }
  where
  margins = marginsOf style (UnderWords Primary) Secondary Connector
  steps = stepsOf (hangingSteps margins)
  edge = lineDepth margins <> margins.halfConnector
    <> fromInt (negate (steps * 56))
  hanging = { x: BigInt.fromInt (steps * 33), y: BigInt.fromInt (steps * 56) }

-- | The word offsets C12 with "nerves" is drawn with, and whether the
-- | lowered start differs from the ordinary one there.
closeFound ∷ Style → Either String Close
closeFound style = do
  drawings ← checkedAll style mentalMoralNerves
  checked ← note "not one drawing" (Array.head drawings)
  last ← note "no muscular" (startIn checked.drawing "muscular")
  first ← note "no mental" (startIn checked.drawing "mental")
  pure { last, first, lowered: startFor BesideDivider /= startFor UnderWords }
  where
  textGap = (garamondSettings unit).textGap
  startFor support =
    vectorOf (wordOffset style Secondary (support Primary) ModifierWord)
  startIn drawing word = do
    label ← labelNamed word drawing
    slant ← ownSlant textGap drawing label
    pure (fromTo slant.from label.start)

-- | C12 with "nerves" for "powers".
mentalMoralNerves ∷ Analysis
mentalMoralNerves = analysisOf sentence [] sentenceTree
  where
  sentence = "The mental, moral, and muscular nerves are improved by use."
  sentenceTree = clauseOf nervesPhrase (verb "are" [ "improved" ]) Nothing
    [ onVerb (prepPhrase "by" (phrase "use" [])) ]
  nervesPhrase = phrase "nerves" [ the "The", coordinated ]
  coordinated = nounsCoordinated (adjective "mental") gaps
  gaps = NonEmptyArray.cons' (understood "and" (adjective "moral"))
    [ conjunction "and" (adjective "muscular") ]

stepsOf ∷ Units → Int
stepsOf units = fromMaybe 0 (BigInt.toInt (toBigInt units))

vectorOf ∷ Offset → Vector
vectorOf (Offset offset) = { x: toBigInt offset.x, y: toBigInt offset.y }

fromTo ∷ Point → Point → Vector
fromTo (Point from) (Point to) =
  { x: toBigInt to.x - toBigInt from.x, y: toBigInt to.y - toBigInt from.y }
