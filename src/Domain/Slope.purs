-- | The whole-number directions approved in the print geometry design.
module Domain.Slope
  ( Slope
  , Dimensions
  , NormalCoefficients
  , SlopeTable
  , Axis
  , threeFour
  , thirtyThreeFiftySix
  , twentyTwentyOne
  , fortyEightFiftyFive
  , allSlopes
  , dimensions
  , bezoutNormal
  , slopes
  , modifierSlant
  , connector
  , forkArm
  , gentleForkArm
  , steepForkArm
  , complementTick
  , phraseFigure
  , modifierDimensions
  , connectorDimensions
  , tickDimensions
  , cornerScale
  , cornerScaleFor
  , cornerPartsPerUnit
  , shearedScaleFor
  , slopeAxes
  ) where

import Prelude

import JS.BigInt (BigInt)
import JS.BigInt as BigInt

type Dimensions = { run ∷ Int, fall ∷ Int, length ∷ Int }

newtype Slope = Slope { triangle ∷ Dimensions, normal ∷ NormalCoefficients }

type NormalCoefficients = { x ∷ Int, y ∷ Int }

type EuclideanStep = { remainder ∷ Int, x ∷ Int, y ∷ Int }

-- | A connector is upright in the same shear as a modifier slant.
type SlopeTable =
  { shared ∷ Slope
  , forkArm ∷ Slope
  , gentleForkArm ∷ Slope
  , steepForkArm ∷ Slope
  , complementTick ∷ Slope
  , phraseFigure ∷ Slope
  }

-- | A directed axis with its Euclidean length.
type Axis = { x ∷ Int, y ∷ Int, length ∷ Int }

threeFour ∷ Slope
threeFour = primitiveSlope { run: 3, fall: 4, length: 5 }

thirtyThreeFiftySix ∷ Slope
thirtyThreeFiftySix = primitiveSlope { run: 33, fall: 56, length: 65 }

twentyTwentyOne ∷ Slope
twentyTwentyOne = primitiveSlope { run: 20, fall: 21, length: 29 }

fortyEightFiftyFive ∷ Slope
fortyEightFiftyFive = primitiveSlope { run: 48, fall: 55, length: 73 }

allSlopes ∷ Array Slope
allSlopes =
  [ threeFour, thirtyThreeFiftySix, twentyTwentyOne, fortyEightFiftyFive ]

-- | G2b ruling 1: modifier slants and connectors share their direction.
-- | G3b ruling 2: closing forks use the gentle or steep direction.
slopes ∷ SlopeTable
slopes =
  { shared: thirtyThreeFiftySix
  , forkArm: threeFour
  , gentleForkArm: twentyTwentyOne
  , steepForkArm: thirtyThreeFiftySix
  , complementTick: fortyEightFiftyFive
  , phraseFigure: twentyTwentyOne -- G4a ruling 3
  }

modifierSlant ∷ Slope
modifierSlant = slopes.shared

connector ∷ Slope
connector = slopes.shared

forkArm ∷ Slope
forkArm = slopes.forkArm

gentleForkArm ∷ Slope
gentleForkArm = slopes.gentleForkArm

steepForkArm ∷ Slope
steepForkArm = slopes.steepForkArm

complementTick ∷ Slope
complementTick = slopes.complementTick

phraseFigure ∷ Slope
phraseFigure = slopes.phraseFigure

modifierDimensions ∷ Dimensions
modifierDimensions = dimensions modifierSlant

connectorDimensions ∷ Dimensions
connectorDimensions = dimensions connector

tickDimensions ∷ Dimensions
tickDimensions = dimensions complementTick

cornerScale ∷ Int
cornerScale = cornerScaleFor slopes

cornerPartsPerUnit ∷ BigInt
cornerPartsPerUnit = BigInt.fromInt cornerScale

dimensions ∷ Slope → Dimensions
dimensions (Slope slope) = slope.triangle

-- | A whole offset with fall · x − run · y = 1 (G2b ruling 9 and R16).
bezoutNormal ∷ Slope → NormalCoefficients
bezoutNormal (Slope slope) = slope.normal

-- | Twice the LCM of the lengths holds half a width in every stroke's
-- | unit normal exactly, including half units for level and upright lines.
cornerScaleFor ∷ SlopeTable → Int
cornerScaleFor table = 2 * lcm shared (lcm arms (lcm tick figure))
  where
  shared = (dimensions table.shared).length
  arms = lcm (lengthOf table.forkArm)
    (lcm (lengthOf table.gentleForkArm) (lengthOf table.steepForkArm))
  lengthOf = _.length <<< dimensions
  tick = (dimensions table.complementTick).length
  figure = (dimensions table.phraseFigure).length

-- | The shear multiplies a y-coordinate by run / fall.
shearedScaleFor ∷ SlopeTable → Int
shearedScaleFor table = cornerScaleFor table * (dimensions table.shared).fall

slopeAxes ∷ Slope → { along ∷ Axis, across ∷ Axis }
slopeAxes slope =
  { along: { x: run, y: fall, length }
  , across: { x: negate fall, y: run, length }
  }
  where
  { run, fall, length } = dimensions slope

-- | The approved triples are primitive, so their legs are coprime.
-- | Start the extended Euclidean algorithm (Knuth, TAOCP vol. 1,
-- | §1.2.1) with coefficients for fall and run in the signed identity.
primitiveSlope ∷ Dimensions → Slope
primitiveSlope triangle = Slope { triangle, normal: extendedEuclid fall run }
  where
  fall = { remainder: triangle.fall, x: 1, y: 0 }
  run = { remainder: triangle.run, x: 0, y: -1 }

-- | Each remainder equals fall · x − run · y. The last nonzero
-- | remainder is the gcd, so its coefficients give the unit numerator.
extendedEuclid ∷ EuclideanStep → EuclideanStep → NormalCoefficients
extendedEuclid previous current
  | current.remainder == 0 = { x: previous.x, y: previous.y }
  | otherwise = extendedEuclid current next
      where
      quotient = previous.remainder / current.remainder
      next =
        { remainder: previous.remainder `mod` current.remainder
        , x: previous.x - quotient * current.x
        , y: previous.y - quotient * current.y
        }
