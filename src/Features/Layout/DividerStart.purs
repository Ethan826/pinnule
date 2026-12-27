-- | Where the word of a subject's last modifier starts when the subject
-- | divider may stand close beside its slant (G4c procedure step 3, owner
-- | ruling 1), and how close the divider may stand.
-- |
-- | Along a slant means from the lower edge of the line it hangs from: the
-- | slant of run r, fall f and length l (33, 56, 65) crosses that edge,
-- | e below the line's center, e l / f along from its top. A divider
-- | standing d from the slant's top, level on the line's center, ends y
-- | below the center, where y is e and the settings' drop of the subject
-- | divider; that end lies (r d + f y) / l - e l / f along the slant. The
-- | lowered start is that value at d = 1.2 tall letters, plus 0.2 tall
-- | letters, taken in one fraction and rounded up (Key p. 42 s. 5, 6, 11
-- | and 15, p. 44 s. 11: words start 1.3 to 1.5 tall letters along). A
-- | nearer divider's end lies higher along the slant, so the start clears
-- | every divider of the window, 0.95 to 1.2 tall letters away.
module Features.Layout.DividerStart
  ( Distances
  , subjectDividerDepth
  , loweredStart
  , loweredSteps
  , closeDistances
  ) where

import Prelude

import Domain.Diagram (Role)
import Domain.Geometry
  ( Offset(..)
  , Units
  , divideRoundingDown
  , divideRoundingUp
  , negateUnits
  , times
  )
import Domain.Slope (Dimensions, modifierDimensions)
import Features.Layout.Settings (hundredths, markLength)
import Features.Layout.Style (Style, halfStroke, settingsOf, tallLetterOf)

-- | The least and the greatest whole distance from the slant's top to the
-- | divider's center at which the divider may stand close beside it.
type Distances = { least ∷ Units, most ∷ Units }

-- | The divider's farthest distance, and the start's distance past its
-- | lower end, in tenths of a tall letter (owner ruling 1).
farthestTenths ∷ Int
farthestTenths = 12

pastEndTenths ∷ Int
pastEndTenths = 2

tenths ∷ Int
tenths = 10

-- | The divider's least distance, in hundredths of a tall letter.
leastHundredths ∷ Int
leastHundredths = 95

-- | How far below the line's center a subject divider on a line of the
-- | role given ends: half the line's stroke and the settings' drop,
-- | rounded up (`Features.Layout.Dividers`).
subjectDividerDepth ∷ Style → Role → Units
subjectDividerDepth style role = halfStroke style role <> divideRoundingUp
  (markLength (tallLetterOf style) (settingsOf style).subjectDividerDrop)
  hundredths

-- | The lowered start along the slant from the lower edge of a line of
-- | the role given: (f (12 r T + 10 f y) - 10 e l² + 2 T l f) / (10 l f),
-- | rounded up.
loweredStart ∷ Style → Role → Units
loweredStart style role = divideRoundingUp numerator (tenths * length * fall)
  where
  { run, fall, length } = modifierDimensions
  tall = tallLetterOf style
  edge = halfStroke style role
  depth = subjectDividerDepth style role
  numerator =
    times fall
      (times (farthestTenths * run) tall <> times (tenths * fall) depth)
      <> negateUnits (times (tenths * length * length) edge)
      <> times (pastEndTenths * length * fall) tall

-- | The least whole steps down the slant from the normal base given at
-- | which a word's advance origin lies the lowered start or more along
-- | the slant: f (b + k l²) >= f l S + e l², where b is the base's
-- | projection on the slant and S the start.
loweredSteps ∷ Dimensions → Style → Role → Offset → Units
loweredSteps { run, fall, length } style role (Offset base) =
  divideRoundingUp
    ( times (fall * length) (loweredStart style role)
        <> times (length * length) (halfStroke style role)
        <> negateUnits (times fall projection)
    )
    (fall * length * length)
  where
  projection = times run base.x <> times fall base.y

-- | The window: from 0.95 tall letters, rounded up, to 1.2, rounded down.
closeDistances ∷ Style → Distances
closeDistances style =
  { least: divideRoundingUp (times leastHundredths tall) hundredths
  , most: divideRoundingDown (times farthestTenths tall) tenths
  }
  where
  tall = tallLetterOf style
