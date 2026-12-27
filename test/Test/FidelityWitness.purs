-- | C08 is F14's witness (G4c ruling 4): "The Suspension Bridge is
-- | stretched across the Niagara river just below the Falls." Its subject's
-- | last modifier, "Suspension", stands close beside the subject divider,
-- | so the fidelity check measures F14 on it twice, the divider's lower end
-- | up the word's first letter and the word's start past that end, and
-- | both lie within the print's range. Drawn and measured by the check's
-- | own code (`scripts/fidelity.mjs`), as `npm run test` runs it.
module Test.FidelityWitness (fidelityWitnessSpec) where

import Prelude

import Data.Array as Array
import Data.String (Pattern(..), contains)
import Effect (Effect)
import Effect.Class (liftEffect)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | Each measurement of the fact given on the sentence given, as "part |
-- | measure | verdict".
foreign import factOfImpl ∷ String → String → Effect (Array String)

fidelityWitnessSpec ∷ Spec Unit
fidelityWitnessSpec = describe "the fidelity check's F14 witness" do
  it "measures F14 twice on C08's Suspension, and both pass" do
    measured ← liftEffect (factOfImpl "C08" "F14")
    { count: Array.length measured
    , onSuspension: Array.all (contains (Pattern "Suspension")) measured
    , passing: Array.all (contains (Pattern "| pass")) measured
    }
      `shouldEqual` { count: 2, onSuspension: true, passing: true }
