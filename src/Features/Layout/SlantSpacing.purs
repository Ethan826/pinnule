-- | Exact normal gaps and along-slant positions (G2b rulings 4–10).
module Features.Layout.SlantSpacing
  ( Support(..)
  , SlantWord(..)
  , wordOffset
  , wordOffsetWith
  , modifierEnd
  , prepositionEnd
  , normalOffset
  , projection
  , attachmentSpacing
  , spacingBetween
  , dropBelowLine
  , strokeEdge
  ) where

import Prelude

import Domain.Diagram (Role)
import Domain.Geometry
  ( Offset(..)
  , Units
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , negateUnits
  , times
  )
import Domain.Primitive (strokeWidth)
import Domain.Slope
  ( Dimensions
  , Slope
  , bezoutNormal
  , dimensions
  , modifierDimensions
  , modifierSlant
  )
import Features.Layout.DividerStart (loweredSteps)
import Features.Layout.Settings (hundredths, markLength)
import Features.Layout.Style
  ( Style
  , fontOf
  , halfStroke
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  , tallLetterOf
  , textGapFor
  )

-- | What a slant hangs from. A dash's lower edge may lie at a different
-- | height from the lattice point where the conjunct's lower slant starts.
-- | `BesideDivider` is a line of words whose subject divider may stand
-- | close beside the slant: its word starts no nearer the line than
-- | `Features.Layout.DividerStart` allows (G4c).
data Support
  = UnderWords Role
  | BesideDivider Role
  | UnderLeg
  | UnderDash Units

data SlantWord = ModifierWord | PrepositionWord

prepositionStartTenths ∷ Int
prepositionStartTenths = 17

-- | The distance from the word's advance to the object (G2b ruling 6).
prepositionTailTenths ∷ Int
prepositionTailTenths = 13

tenths ∷ Int
tenths = 10

stepProjection ∷ Int
stepProjection = stepProjectionFor modifierDimensions

-- | The nearest whole point at the prescribed normal gap and start,
-- | moved down the slant to the first point that clears both boxes.
wordOffset ∷ Style → Role → Support → SlantWord → Offset
wordOffset = wordOffsetWith modifierSlant

-- | Place a word on the lattice of the supplied slope.
wordOffsetWith ∷ Slope → Style → Role → Support → SlantWord → Offset
wordOffsetWith slope style role support word =
  advanceFrom triangle base (lowered (max nearest clears))
  where
  lowered steps = case support of
    BesideDivider lineRole →
      max steps (loweredSteps triangle style lineRole base)
    _ → steps
  triangle = dimensions slope
  base = normalBase slope (textGapFor style role)
  nearest = nearestStep triangle base (edgeOf style support)
    (times (startTenths word) (tallLetterOf style))
  clears = clearanceStep triangle style support role base

-- | The first end that reaches the word's advance and its tail.
modifierEnd ∷ Style → Offset → Units → Units
modifierEnd style offset advance = times modifierDimensions.length
  (divideRoundingUp end scaledStep)
  where
  tail = markLength (tallLetterOf style) (settingsOf style).slantExtension
  end = times hundredths (endProjection offset advance)
    <> times modifierDimensions.length tail
  scaledStep = hundredths * stepProjection

-- | The first step whose object's upper edge is far enough past the word.
prepositionEnd ∷ Style → Role → Offset → Units → Units
prepositionEnd style role offset advance = divideRoundingUp numerator
  (tenths * fall * stepProjection)
  where
  { fall, length } = modifierDimensions
  tail = times prepositionTailTenths (tallLetterOf style)
  pastWord = times (tenths * fall) (endProjection offset advance)
  margin = times (fall * length) tail
  edge = times (tenths * stepProjection) (halfStroke style role)
  numerator = pastWord <> margin <> edge

-- | The closest whole point to the normal offset for a raised word.
normalOffset ∷ Units → Offset
normalOffset gap =
  advanceFrom modifierDimensions base
    (nearestStep modifierDimensions base mempty mempty)
  where
  base = normalBase modifierSlant gap

-- | The dot product with the unnormalized modifier direction.
projection ∷ Offset → Units
projection = projectionFor modifierDimensions

-- | The attachment gap also keeps parallel text boxes clear of each
-- | other and the next stroke clear of the previous box.
attachmentSpacing ∷ Style → Role → Units
attachmentSpacing style role = spacingBetween style role role

-- | Adjacent slanted labels can have different center gaps (G2b ruling 4).
-- | Project their gap difference onto the same normal as their boxes.
spacingBetween ∷ Style → Role → Role → Units
spacingBetween style before after = max settings.attachmentGap
  (max textSpacing strokeSpacing)
  where
  { fall, length } = modifierDimensions
  settings = settingsOf style
  font = fontOf style
  width = strokeWidth (strokeFor style after)
  difference = textGapFor style before <> negateUnits (textGapFor style after)
  textSpacing = divideRoundingUp
    (times length (font.ascent <> font.descent <> difference))
    fall
  reach = textGapFor style before <> font.ascent
  strokeSpacing = divideRoundingUp
    (times (2 * length) reach <> times length width)
    (2 * fall)

-- | The drop for a leg below words: the hang gap, or the font's descent
-- | below the line and a hair, if deeper. Joined modifiers' labels no
-- | longer use it (`Features.Layout.CoordinationSpacing`).
dropBelowLine ∷ Style → Role → Units
dropBelowLine style role = max settings.hangGap
  (descent <> negateUnits (textGapFor style role) <> sixteenthOfEm settings)
  where
  settings = settingsOf style
  descent = (fontOf style).descent

-- | Half the stroke a slant hangs from, rounded up: the line's, in the
-- | line's own role; a leg's, in the branch's role; a dash's given edge.
strokeEdge ∷ Style → Support → Role → Units
strokeEdge style UnderLeg role = halfStroke style role
strokeEdge style support _ = edgeOf style support

-- | G2b rulings 5 and 6. Measure from the supporting line's edge.
startTenths ∷ SlantWord → Int
startTenths ModifierWord = tenths
startTenths PrepositionWord = prepositionStartTenths

-- | The slope's Bézout identity gives one solution for the normal gap
-- | (G2b ruling 9). All others are whole slope steps from it.
normalBase ∷ Slope → Units → Offset
normalBase slope gap = Offset { x: times x scaled, y: times y scaled }
  where
  { x, y } = bezoutNormal slope
  scaled = times (dimensions slope).length gap

advanceFrom ∷ Dimensions → Offset → Units → Offset
advanceFrom { run, fall } (Offset base) steps = Offset
  { x: base.x <> times run steps
  , y: base.y <> times fall steps
  }

-- | Take the nearest point without first rounding the edge intersection
-- | or the distance along the slant. Ties go down the slant.
nearestStep ∷ Dimensions → Offset → Units → Units → Units
nearestStep triangle base edge distance = divideRoundingDown
  (target <> negateUnits origin <> fromInt (lattice / 2))
  lattice
  where
  { fall, length } = triangle
  scale = tenths * fall
  step = stepProjectionFor triangle
  lattice = scale * step
  origin = times scale (projectionFor triangle base)
  target = times (tenths * step) edge <> times (length * fall)
    distance

projectionFor ∷ Dimensions → Offset → Units
projectionFor { run, fall } (Offset point) =
  times run point.x <> times fall point.y

stepProjectionFor ∷ Dimensions → Int
stepProjectionFor { length } = length * length

endProjection ∷ Offset → Units → Units
endProjection offset advance = projection offset
  <> times modifierDimensions.length advance

edgeOf ∷ Style → Support → Units
edgeOf style (UnderWords role) = halfStroke style role
edgeOf style (BesideDivider role) = halfStroke style role
edgeOf _ (UnderDash edge) = edge
edgeOf _ UnderLeg = mempty

-- | For clearance, a leg still has a stroke even though the start is
-- | measured from its corner. On a word-bearing line, use a tall-letter
-- | box for descenders and the full ascent box for the stroke.
clearanceStep ∷ Dimensions → Style → Support → Role → Offset → Units
clearanceStep triangle style support role (Offset base) = divideRoundingUp
  (required <> negateUnits (times length base.y))
  (length * fall)
  where
  { run, fall, length } = triangle
  edge = strokeEdge style support role
  stroke = times length edge <> times run (fontOf style).ascent
  required = max stroke (descenderFloor triangle style support stroke)

descenderFloor ∷ Dimensions → Style → Support → Units → Units
descenderFloor triangle style (UnderWords role) _ =
  wordsFloor triangle style role
descenderFloor triangle style (BesideDivider role) _ =
  wordsFloor triangle style role
descenderFloor _ _ _ stroke = stroke

-- | Under a line of words, the descenders' depth below the line and a
-- | tall letter's box beside the slant.
wordsFloor ∷ Dimensions → Style → Role → Units
wordsFloor { run, length } style role =
  times length descent <> times run (tallLetterOf style)
  where
  descent = (fontOf style).descent <> negateUnits (textGapFor style role)
    <> sixteenthOfEm (settingsOf style)
