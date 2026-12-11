-- | The rows drawn in the relative clauses' geometry tests (P3-T02b's
-- | table): D08 to D11, D15, D16, DS03 to DS07, and two clauses side by
-- | side on one line, the left one wide. Each names its clauses, by the
-- | verb on each clause's own line and its relative word as drawn, and
-- | where its ports stand (`Test.RelativeRuns`): a subject relative's
-- | before its clause's subject divider, any other at its line's end.
module Test.RelativeRows
  ( DrawnRow
  , rows
  , sideBySide
  , lettersAndDogs
  ) where

import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (NounModifier(..), plainAdjective)
import Test.RelativeAnalyses
  ( dogThatBitTheMan
  , heDidWhatWasRight
  , heWhoHesitates
  , manWhoKnowsAndWoman
  , manWhomISaw
  , measuresAdamsFramed
  , menWhoWroteLetters
  , placeToWhichYouReferred
  , sagesTheWorldSaw
  , sheThatISpokeTo
  , theyThatTouchPitch
  )
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , partOf
  , phraseOn
  , single
  )
import Test.RelativeRuns (PortAt(..), Relatives)

-- | A row: its ID, its analysis, and its clauses as drawn.
type DrawnRow = { id ∷ String, analysis ∷ Analysis, relatives ∷ Relatives }

rows ∷ Array DrawnRow
rows =
  [ row "D08" theyThatTouchPitch BeforeDivider [ clause "touch" "that" ]
  , row "D09" measuresAdamsFramed AtLineEnd [ clause "framed" "which" ]
  , row "D10" sheThatISpokeTo AtLineEnd [ clause "spoke" "that" ]
  , row "D11" placeToWhichYouReferred AtLineEnd [ clause "referred" "which" ]
  , row "D15" sagesTheWorldSaw AtLineEnd [ clause "saw" "(that)" ]
  , row "D16" heDidWhatWasRight BeforeDivider [ clause "was" "what" ]
  , row "DS03" manWhomISaw AtLineEnd [ clause "saw" "whom" ]
  , row "DS04" heWhoHesitates BeforeDivider [ clause "hesitates" "who" ]
  , row "DS05" manWhoKnowsAndWoman BeforeDivider [ clause "knows" "who" ]
  , row "DS06" menWhoWroteLetters BeforeDivider
      [ clause "wrote" "who", clause "broke" "that" ]
  , row "DS07" dogThatBitTheMan BeforeDivider
      [ clause "bit" "that", clause "owns" "that" ]
  , row sideBySide lettersAndDogs BeforeDivider
      [ clause "wrote" "who", clause "barked" "that" ]
  ]
  where
  row id analysis port clauses =
    { id, analysis, relatives: { clauses, port } }
  clause verb relative = { verb, relative }

-- | Two clauses on the sentence's line, the left one wide.
sideBySide ∷ String
sideBySide = "letters and dogs"

-- | "Men who wrote long letters to distant friends praised dogs that
-- | barked.": two clauses on the sentence's line, the left one wide.
lettersAndDogs ∷ Analysis
lettersAndDogs = analysisOf
  "Men who wrote long letters to distant friends praised dogs that barked."
  ( clauseOf (single (Noun "Men") [ clauseOn whoWrote ])
      ( partOf [ "praised" ] []
          (Just (single (Noun "dogs") [ clauseOn thatBarked ]))
          Nothing
      )
  )
  where
  whoWrote = clauseOf (single (Relative "who") [])
    ( partOf [ "wrote" ]
        [ phraseOn "to"
            (single (Noun "friends") [ Adjective (plainAdjective "distant") ])
        ]
        (Just (single (Noun "letters") [ Adjective (plainAdjective "long") ]))
        Nothing
    )
  thatBarked = clauseOf (single (Relative "that") [])
    (partOf [ "barked" ] [] Nothing Nothing)
