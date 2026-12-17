-- | The whole-number directions approved in the print geometry design.
module Domain.Slope
  ( Slope
  , Dimensions
  , SlopeTable
  , Axis
  , threeFour
  , thirtyThreeFiftySix
  , twentyTwentyOne
  , fortyEightFiftyFive
  , allSlopes
  , dimensions
  , slopes
  , modifierSlant
  , connector
  , forkArm
  , complementTick
  , modifierDimensions
  , connectorDimensions
  , forkDimensions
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

newtype Slope = Slope Dimensions

-- | A connector is upright in the same shear as a modifier slant.
type SlopeTable = { shared ∷ Slope, forkArm ∷ Slope, complementTick ∷ Slope }

-- | A directed axis with its Euclidean length.
type Axis = { x ∷ Int, y ∷ Int, length ∷ Int }

threeFour ∷ Slope
threeFour = Slope { run: 3, fall: 4, length: 5 }

thirtyThreeFiftySix ∷ Slope
thirtyThreeFiftySix = Slope { run: 33, fall: 56, length: 65 }

twentyTwentyOne ∷ Slope
twentyTwentyOne = Slope { run: 20, fall: 21, length: 29 }

fortyEightFiftyFive ∷ Slope
fortyEightFiftyFive = Slope { run: 48, fall: 55, length: 73 }

allSlopes ∷ Array Slope
allSlopes =
  [ threeFour, thirtyThreeFiftySix, twentyTwentyOne, fortyEightFiftyFive ]

-- | The directions used by layout, one setting per independent role.
slopes ∷ SlopeTable
slopes =
  { shared: threeFour
  , forkArm: threeFour
  , complementTick: threeFour
  }

modifierSlant ∷ Slope
modifierSlant = slopes.shared

connector ∷ Slope
connector = slopes.shared

forkArm ∷ Slope
forkArm = slopes.forkArm

complementTick ∷ Slope
complementTick = slopes.complementTick

modifierDimensions ∷ Dimensions
modifierDimensions = dimensions modifierSlant

connectorDimensions ∷ Dimensions
connectorDimensions = dimensions connector

forkDimensions ∷ Dimensions
forkDimensions = dimensions forkArm

tickDimensions ∷ Dimensions
tickDimensions = dimensions complementTick

cornerScale ∷ Int
cornerScale = cornerScaleFor slopes

cornerPartsPerUnit ∷ BigInt
cornerPartsPerUnit = BigInt.fromInt cornerScale

dimensions ∷ Slope → Dimensions
dimensions (Slope triangle) = triangle

-- | Twice the LCM of the lengths holds half a width in every stroke's
-- | unit normal exactly, including half units for level and upright lines.
cornerScaleFor ∷ SlopeTable → Int
cornerScaleFor table = 2 * lcm shared (lcm arm tick)
  where
  shared = (dimensions table.shared).length
  arm = (dimensions table.forkArm).length
  tick = (dimensions table.complementTick).length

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
