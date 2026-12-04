-- | Each reference analysis of the Phase 2 corpus drawn so far, built by
-- | hand, with its row's ID (`docs/corpus/phase-2.md`).
module Test.CorpusReferences
  ( Reference
  , references
  ) where

import Domain.Grammar (Analysis)
import Test.AppositiveAnalyses (lampOfLife, sailorsOfDover)
import Test.CompoundAnalyses
  ( anxiousWives
  , bothFriendAndFoe
  , cottonGrows
  , everyStalk
  , formsAndKinds
  , jamesAndJohn
  , jamesStudies
  , moonRevolves
  , onSundays
  )
import Test.CoordinatedAnalyses
  ( deliberatelyAndPresumptuously
  , heroOfTheBook
  , mentalMoralMuscular
  , sortOfGunpowder
  )
import Test.CorpusAnalyses
  ( highlyEnjoyable
  , stillMoreRapidly
  , veryKindly
  , veryQuietly
  )
import Test.NameAnalyses
  ( aFoolsBolt
  , bodyOfNapoleon
  , charterOak
  , elizabethsFavorite
  , johnTheDisciple
  , kingJamessTranslation
  , stPaulTheApostle
  )
import Test.PhraseAnalyses
  ( diedIntoNoon
  , justBelowTheFalls
  , observatoryInEurope
  , onlyInTheAtmosphere
  , pitchOfTheNote
  )

type Reference = { id ∷ String, analysis ∷ Analysis }

-- | Each reference analysis drawn so far, in the table's order.
references ∷ Array Reference
references =
  [ { id: "C01", analysis: veryQuietly }
  , { id: "C02", analysis: highlyEnjoyable }
  , { id: "C03", analysis: stillMoreRapidly }
  , { id: "C04", analysis: veryKindly }
  , { id: "C05", analysis: pitchOfTheNote }
  , { id: "C06", analysis: diedIntoNoon }
  , { id: "C07", analysis: onlyInTheAtmosphere }
  , { id: "C08", analysis: justBelowTheFalls }
  , { id: "C09", analysis: observatoryInEurope }
  , { id: "C10", analysis: bodyOfNapoleon }
  , { id: "C11", analysis: bothFriendAndFoe }
  , { id: "C12", analysis: mentalMoralMuscular }
  , { id: "C13", analysis: deliberatelyAndPresumptuously }
  , { id: "C14", analysis: heroOfTheBook }
  , { id: "C15", analysis: sortOfGunpowder }
  , { id: "C16", analysis: formsAndKinds }
  , { id: "C17", analysis: jamesAndJohn }
  , { id: "C18", analysis: moonRevolves }
  , { id: "C19", analysis: everyStalk }
  , { id: "C20", analysis: elizabethsFavorite }
  , { id: "C21", analysis: stPaulTheApostle }
  , { id: "C22", analysis: johnTheDisciple }
  , { id: "C23", analysis: lampOfLife }
  , { id: "C24", analysis: aFoolsBolt }
  , { id: "C25", analysis: kingJamessTranslation }
  , { id: "C26", analysis: charterOak }
  , { id: "S01", analysis: anxiousWives }
  , { id: "S02", analysis: cottonGrows }
  , { id: "S03", analysis: onSundays }
  , { id: "S04", analysis: jamesStudies }
  , { id: "S05", analysis: sailorsOfDover }
  ]
