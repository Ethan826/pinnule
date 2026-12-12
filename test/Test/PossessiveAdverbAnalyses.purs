-- | The analyses of P3-T02c's drawn corpus rows, built by hand (rulings 1
-- | and 2): D12, a relative possessive on its clause's subject; D13 and
-- | D14, a relative adverb on its clause's verb.
module Test.PossessiveAdverbAnalyses
  ( unhappyIsTheMan
  , depotIsAPlace
  , youthIsTheTime
  , whoseOn
  , adverbOn
  ) where

import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( NounModifier(..)
  , plainAdjective
  , plainAdverb
  )
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , nounPhrase
  , nounPhraseOn
  , partOf
  , single
  )

-- | The relative possessive given, as a noun's modifier.
whoseOn ∷ String → NounModifier
whoseOn = RelativePossessive

-- | The relative adverb given, as a verb's modifier.
adverbOn ∷ String → VerbModifier
adverbOn = VerbModifier.RelativeAdverb

-- | D12, "Unhappy is the man whose mother does not make all mothers
-- | interesting." (HL 59.16).
unhappyIsTheMan ∷ Analysis
unhappyIsTheMan = analysisOf
  "Unhappy is the man whose mother does not make all mothers interesting."
  ( clauseOf (single (Noun "man") [ Article "the", clauseOn whoseMother ])
      (partOf [ "is" ] [] Nothing (Just unhappy))
  )
  where
  unhappy = Subjective (Single (AdjectiveAttribute (plainAdjective "Unhappy")))
  whoseMother = clauseOf (single (Noun "mother") [ whoseOn "whose" ])
    ( partOf [ "does", "make" ]
        [ VerbModifier.Adverb (plainAdverb "not") ]
        (Just (single (Noun "mothers") [ Adjective (plainAdjective "all") ]))
        (Just interesting)
    )
  interesting =
    Objective (Single (AdjectiveAttribute (plainAdjective "interesting")))

-- | D13, "A depot is a place where stores are deposited." (HL 60.12).
depotIsAPlace ∷ Analysis
depotIsAPlace = analysisOf "A depot is a place where stores are deposited."
  ( clauseOf (single (Noun "depot") [ Article "A" ])
      (partOf [ "is" ] [] Nothing (Just place))
  )
  where
  place = Subjective
    ( Single
        ( NounAttribute
            (nounPhrase (Noun "place") [ Article "a", clauseOn whereStores ])
        )
    )
  whereStores = clauseOf (single (Noun "stores") [])
    (partOf [ "are", "deposited" ] [ adverbOn "where" ] Nothing Nothing)

-- | D14, "Youth is the time when the seeds of character are sown."
youthIsTheTime ∷ Analysis
youthIsTheTime =
  analysisOf "Youth is the time when the seeds of character are sown."
    ( clauseOf (single (Noun "Youth") [])
        (partOf [ "is" ] [] Nothing (Just time))
    )
  where
  time = Subjective
    ( Single
        ( NounAttribute
            (nounPhrase (Noun "time") [ Article "the", clauseOn whenSeeds ])
        )
    )
  whenSeeds = clauseOf (single (Noun "seeds") seedsModifiers)
    (partOf [ "are", "sown" ] [ adverbOn "when" ] Nothing Nothing)
  seedsModifiers =
    [ Article "the"
    , nounPhraseOn "of" (single (Noun "character") [])
    ]
