// The inputs the slow-whole gate's tests start from
// (scripts/slow-whole.test.mjs and scripts/slow-whole-layout.test.mjs): a
// small list of five tests in four parts, four jobs that succeeded, and the
// parts' directory as the jobs upload it, each part's file in the directory
// of its job. Each passes; a test changes one thing in them.

import { wholeFindings } from "./slow-whole.mjs"

export const goodList = [
  "2\tb » one",
  "1\tb » two",
  "1\tc » three",
  "3\td » four",
  "4\te » five",
].map((line) => `${line}\n`).join("")

export const goodFiles = {
  1: "b » two\nc » three\n",
  2: "b » one\n",
  3: "d » four\n",
  4: "e » five\n",
}

export const job = (result) => ({ result, outputs: {} })

export const goodNeeds = {
  "slow-1": job("success"),
  "slow-2": job("success"),
  "slow-3": job("success"),
  "slow-4": job("success"),
}

/** The parts' directory as the jobs upload it: each part's file in the
 * directory of its job, which holds nothing for a part given undefined. */
export const treeOf = (files) => Object.fromEntries(Object.entries(files)
  .map(([part, text]) => [`slow-${part}`,
    text === undefined ? {} : { [`slow-${part}.txt`]: text }]))

export const goodTree = treeOf(goodFiles)

/** The findings for the good inputs with the changes given. */
export const findingsWith = ({
  needs = JSON.stringify(goodNeeds),
  list = goodList,
  files = {},
  tree = treeOf({ ...goodFiles, ...files }),
} = {}) => wholeFindings({ needs, list, tree })

/** The directories of the jobs slow-1 and slow-2 if they had exchanged
 * their parts and their uploads' paths, under their own artifacts' names. */
export const exchanged = {
  "slow-1": { "slow-2.txt": goodFiles[2] },
  "slow-2": { "slow-1.txt": goodFiles[1] },
}

export const exchangedFindings = [
  "slow-1's directory holds slow-2.txt, which is not slow-1.txt",
  "slow-1 wrote no slow-1.txt",
  "slow-2's directory holds slow-1.txt, which is not slow-2.txt",
  "slow-2 wrote no slow-2.txt",
]
