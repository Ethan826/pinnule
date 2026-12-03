// Counterexample programs for the tier gate's tests
// (scripts/tiers.test.mjs), each a small PureScript program that compiles
// with no warning, so every import is used. A program is the good one
// with some modules changed; each line's `@` stands for the program's
// name, which prefixes its modules. Each gives the findings it must.

/** A spec module `@.<name>` with one test. */
const specModule = (name) => {
  const spec = `${name.toLowerCase()}Spec`
  return [
    `module @.${name} (${spec}) where`,
    "import Prelude",
    "import Test.Spec (Spec, it)",
    `${spec} :: Spec Unit`,
    `${spec} = it "${name} runs" (pure unit)`,
  ]
}

/** Two tiers, a spec module in each, and properties the fast tier runs
 * small and the slow one full. */
export const goodProgram = {
  Main: [
    "module @.Main (main, tierSpec) where",
    "import Prelude",
    "import Data.Maybe (Maybe(..), maybe)",
    "import Effect (Effect)",
    "import @.Tier.Fast (fastSpec)",
    "import @.Tier.Slow (slowSpec)",
    "import Test.Spec (Spec)",
    "main :: Effect Unit",
    "main = maybe (pure unit) (const (pure unit)) (tierSpec \"fast\")",
    "tierSpec :: String -> Maybe (Spec Unit)",
    "tierSpec \"fast\" = Just fastSpec",
    "tierSpec \"slow\" = Just slowSpec",
    "tierSpec _ = Nothing",
  ],
  "Tier.Fast": [
    "module @.Tier.Fast (fastSpec) where",
    "import Prelude",
    "import Data.Foldable (for_)",
    "import @.A (aSpec)",
    "import @.Props (props)",
    "import Test.Spec (Spec, it)",
    "fastSpec :: Spec Unit",
    "fastSpec = do",
    "  aSpec",
    "  for_ props.checks \\check -> it check.name (check.check check.small)",
  ],
  "Tier.Slow": [
    "module @.Tier.Slow (slowSpec) where",
    "import Prelude",
    "import Data.Foldable (for_)",
    "import @.B (bSpec)",
    "import @.Props (props)",
    "import Test.Spec (Spec, it)",
    "slowSpec :: Spec Unit",
    "slowSpec = do",
    "  bSpec",
    "  for_ props.checks \\check -> it check.name (check.check check.full)",
  ],
  A: specModule("A"),
  B: specModule("B"),
  Props: [
    "module @.Props (props) where",
    "import Prelude",
    "import Test.QuickCheck.Gen (chooseInt)",
    "import Test.Sampled (SampledGroup, defaultSizes, property)",
    "props :: SampledGroup",
    "props = { path: [ \"props\" ], checks: [ property defaultSizes",
    "  \"holds\" ((_ >= 0) <$> chooseInt 0 9) ] }",
  ],
}

const replaced = (lines, from, to) =>
  lines.map((line) => line === from ? to : line)

/** Each counterexample: its change to the good program, and the findings
 * it must give. */
export const programs = {
  Good: { change: {}, findings: [] },
  Neither: {
    change: { C: specModule("C") },
    findings: ["Neither.C is in neither tier"],
  },
  Both: {
    change: {
      "Tier.Slow": replaced(
        replaced(goodProgram["Tier.Slow"], "import @.B (bSpec)",
          "import @.A (aSpec)\nimport @.B (bSpec)"),
        "  bSpec", "  aSpec\n  bSpec"),
    },
    findings: ["Both.A is in both tiers"],
  },
  // A spec module whose helper another spec takes, its own spec in no tier.
  Helper: {
    change: {
      A: [
        "module @.A (aSpec) where",
        "import Prelude",
        "import @.C (word)",
        "import Test.Spec (Spec, it)",
        "aSpec :: Spec Unit",
        "aSpec = it word (pure unit)",
      ],
      C: [
        "module @.C (cSpec, word) where",
        "import Prelude",
        "import Test.Spec (Spec, it)",
        "word :: String",
        "word = \"A runs\"",
        "cSpec :: Spec Unit",
        "cSpec = it \"C runs\" (pure unit)",
      ],
    },
    findings: ["Helper.C is in neither tier"],
  },
  // A spec module that never imports Test.Spec, but a re-export of it.
  Reexport: {
    change: {
      Words: [
        "module @.Words (module Exports) where",
        "import Test.Spec (Spec, it) as Exports",
      ],
      D: [
        "module @.D (dSpec) where",
        "import Prelude",
        "import @.Words (Spec, it)",
        "dSpec :: Spec Unit",
        "dSpec = it \"D runs\" (pure unit)",
      ],
    },
    findings: ["Reexport.D is in neither tier"],
  },
  // Both roots imported and used, but the fast one run for both names.
  Routed: {
    change: {
      Main: replaced(goodProgram.Main, "tierSpec \"slow\" = Just slowSpec",
        "tierSpec \"slow\" = Just fastSpec\n" +
        "tierSpec \"every\" = Just (fastSpec *> slowSpec)"),
    },
    findings: ["Routed.Main does not run Routed.Tier.Slow.slowSpec for slow"],
  },
  Bypassed: {
    change: {
      Main: replaced(goodProgram.Main,
        "main = maybe (pure unit) (const (pure unit)) (tierSpec \"fast\")",
        "main = maybe (pure unit) (const (pure unit)) (Just unit)"),
    },
    findings: ["Bypassed.Main.main does not run through " +
      "Bypassed.Main.tierSpec"],
  },
  Unsampled: {
    change: {
      "Tier.Slow": [
        "module @.Tier.Slow (slowSpec) where",
        "import Prelude",
        "import @.B (bSpec)",
        "import Test.Spec (Spec)",
        "slowSpec :: Spec Unit",
        "slowSpec = bSpec",
      ],
    },
    findings: ["Unsampled.Props.props defines properties the slow tier " +
      "does not run"],
  },
}

/** Where a program's entry point and roots are. */
export const layoutOf = (prefix) => ({
  entry: { module: `${prefix}.Main`, main: "main", tierSpec: "tierSpec" },
  roots: {
    fast: { module: `${prefix}.Tier.Fast`, value: "fastSpec" },
    slow: { module: `${prefix}.Tier.Slow`, value: "slowSpec" },
  },
})
