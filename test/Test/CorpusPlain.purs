-- | P2-T04's corpus rows drawn without `--embed-font`, byte for byte at
-- | the G2e1 geometry (P2-T04c round 1, F3). C01 to C09 are kept by
-- | P2-T02 and P2-T03 (`Test.Corpus`); these are the rest drawn so far,
-- | kept in `test/fixtures/p2-t04c-plain/corpus/`. `npm run
-- | gallery` (scripts/gallery-write.mjs) writes them from `compoundRows`.
module Test.CorpusPlain (compoundRows, plainBefore, corpusPlainSpec) where

import Prelude

import Data.Foldable (for_)
import Test.Corpus (drawnAsKept)
import Test.Spec (Spec, describe, it)

-- | Where the drawings are kept.
plainBefore ∷ String
plainBefore = "test/fixtures/p2-t04c-plain/corpus"

-- | P2-T04's rows and the supplemental rows, which no earlier fixture
-- | keeps.
compoundRows ∷ Array String
compoundRows =
  [ "C11", "C16", "C17", "C18", "C19", "S01", "S02", "S03", "S04" ]

corpusPlainSpec ∷ Spec Unit
corpusPlainSpec = describe "the Phase 2 corpus, without the font" do
  it "draws C11, C16 to C19 and S01 to S04 at G2e1 geometry" do
    for_ compoundRows (drawnAsKept plainBefore)
