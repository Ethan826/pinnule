-- | P2-T04's corpus rows drawn without `--embed-font`, byte for byte as
-- | the base of P2-T04c drew them (P2-T04c round 1, F3): the option
-- | leaves the plain output as it was. C01 to C09 are kept already, by
-- | P2-T02 and P2-T03 (`Test.Corpus`); these are the rest drawn so far,
-- | kept in `test/fixtures/p2-t04c-plain/corpus/`, copied from drawings
-- | of that revision checked against it before the change.
module Test.CorpusPlain (corpusPlainSpec) where

import Prelude

import Data.Foldable (for_)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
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
  it "draws C11, C16 to C19 and S01 to S04 as before P2-T04c" do
    metrics ← liftEffect
      (readTextFile UTF8 "assets/fonts/eb-garamond/metrics.json")
    for_ compoundRows (drawnAsKept metrics plainBefore)
