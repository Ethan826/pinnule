-- | The reference analyses of the Phase 2 corpus rows of P2-T02
-- | (`docs/corpus/phase-2.md`), built by hand: each sentence's adverbs
-- | of adjectives and of adverbs, from HL Lesson 14.
module Test.CorpusAnalyses
  ( veryQuietly
  , highlyEnjoyable
  , stillMoreRapidly
  , veryKindly
  ) where

import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier as Modifier
import Test.Analyses
  ( adjective
  , adjectiveWith
  , adverb
  , adverbPhrase
  , adverbWith
  , analysisOf
  , clauseOf
  , phrase
  , verb
  )

-- | C01, HL 14.1: "very" modifies "quietly".
veryQuietly ∷ Analysis
veryQuietly = analysisOf "The leaves fall very quietly." []
  ( clauseOf (phrase "leaves" [ Modifier.Article "The" ]) (verb "fall" [])
      Nothing
      [ adverbWith "quietly" [ adverbPhrase "very" [] ] ]
  )

-- | C02, HL 14.8: "highly" modifies "enjoyable".
highlyEnjoyable ∷ Analysis
highlyEnjoyable = analysisOf
  "A highly enjoyable entertainment was provided."
  []
  ( clauseOf
      ( phrase "entertainment"
          [ Modifier.Article "A"
          , adjectiveWith "enjoyable" [ adverbPhrase "highly" [] ]
          ]
      )
      (verb "was" [ "provided" ])
      Nothing
      []
  )

-- | C03, HL 14.12: "still" modifies "more", which modifies "rapidly".
stillMoreRapidly ∷ Analysis
stillMoreRapidly = analysisOf "We now travel still more rapidly." []
  ( clauseOf
      { head: Head.Pronoun "We", modifiers: [], appositive: Nothing }
      (verb "travel" [])
      Nothing
      [ adverb "now"
      , adverbWith "rapidly"
          [ adverbPhrase "more" [ adverbPhrase "still" [] ] ]
      ]
  )

-- | C04, HL 14.6: "very" modifies "kindly", inside the verb "was
-- | received".
veryKindly ∷ Analysis
veryKindly = analysisOf "The timely suggestion was very kindly received."
  []
  ( clauseOf
      (phrase "suggestion" [ Modifier.Article "The", adjective "timely" ])
      (verb "was" [ "received" ])
      Nothing
      [ adverbWith "kindly" [ adverbPhrase "very" [] ] ]
  )
