-- | The analyses of the Phase 3 corpus rows with relative clauses, built
-- | by hand (P3-T02b): D08 to D11, D15, D16 and DS03 to DS07, as
-- | `docs/corpus/phase-3/<ID>.json` holds them.
module Test.RelativeAnalyses
  ( theyThatTouchPitch
  , measuresAdamsFramed
  , sheThatISpokeTo
  , placeToWhichYouReferred
  , sagesTheWorldSaw
  , heDidWhatWasRight
  , manWhomISaw
  , heWhoHesitates
  , manWhoKnowsAndWoman
  , menWhoWroteLetters
  , dogThatBitTheMan
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..), Joiner(Conjunction))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( NounModifier(..)
  , mkNominal
  , plainAdjective
  , plainAdverb
  )
import Domain.Grammar.VerbModifier as VerbModifier
import Test.RelativeBuilders
  ( adjectiveComplement
  , analysisOf
  , clauseOf
  , clauseOn
  , nameOf
  , nounPhrase
  , nounPhraseOn
  , partOf
  , phraseOn
  , refusedByMistake
  , single
  )

-- | D08, HL 59.1.
theyThatTouchPitch ∷ Analysis
theyThatTouchPitch = analysisOf "They that touch pitch will be defiled."
  ( clauseOf (single (Pronoun "They") [ clauseOn thatTouchPitch ])
      (partOf [ "will", "be", "defiled" ] [] Nothing Nothing)
  )
  where
  thatTouchPitch = clauseOf (single (Relative "that") [])
    (partOf [ "touch" ] [] (Just (single (Noun "pitch") [])) Nothing)

-- | D09, HL 59.6.
measuresAdamsFramed ∷ Analysis
measuresAdamsFramed = analysisOf
  ( "The thirteen colonies were welded together by the measures which "
      <> "Samuel Adams framed."
  )
  ( clauseOf
      ( single (Noun "colonies")
          [ Article "The", Adjective (plainAdjective "thirteen") ]
      )
      ( partOf [ "were", "welded" ]
          [ VerbModifier.Adverb (plainAdverb "together")
          , phraseOn "by"
              (single (Noun "measures") [ Article "the", clauseOn adamsFramed ])
          ]
          Nothing
          Nothing
      )
  )
  where
  adamsFramed = clauseOf (single (nameOf [ "Samuel", "Adams" ]) [])
    (partOf [ "framed" ] [] (Just (single (Relative "which") [])) Nothing)

-- | D10, HL 59.11.
sheThatISpokeTo ∷ Analysis
sheThatISpokeTo = analysisOf "She that I spoke to was blind."
  ( clauseOf (single (Pronoun "She") [ clauseOn iSpokeTo ])
      (partOf [ "was" ] [] Nothing (Just (adjectiveComplement "blind")))
  )
  where
  iSpokeTo = clauseOf (single (Pronoun "I") [])
    ( partOf [ "spoke" ] [ phraseOn "to" (single (Relative "that") []) ]
        Nothing
        Nothing
    )

-- | D11, HL 59.8.
placeToWhichYouReferred ∷ Analysis
placeToWhichYouReferred = analysisOf "I found the place to which you referred."
  ( clauseOf (single (Pronoun "I") [])
      ( partOf [ "found" ] []
          (Just (single (Noun "place") [ Article "the", clauseOn youReferred ]))
          Nothing
      )
  )
  where
  youReferred = clauseOf (single (Pronoun "you") [])
    ( partOf [ "referred" ] [ phraseOn "to" (single (Relative "which") []) ]
        Nothing
        Nothing
    )

-- | D15, HL 60.3: the relative understood.
sagesTheWorldSaw ∷ Analysis
sagesTheWorldSaw = analysisOf
  "Socrates was one of the greatest sages the world ever saw."
  ( clauseOf (single (nameOf [ "Socrates" ]) [])
      ( partOf [ "was" ] [] Nothing
          ( Just
              ( Subjective
                  ( Single
                      ( NounAttribute
                          ( nounPhrase (Pronoun "one")
                              [ nounPhraseOn "of" sages ]
                          )
                      )
                  )
              )
          )
      )
  )
  where
  sages = single (Noun "sages")
    [ Article "the", Adjective (plainAdjective "greatest"), clauseOn worldSaw ]
  worldSaw = clauseOf (single (Noun "world") [ Article "the" ])
    ( partOf [ "saw" ] [ VerbModifier.Adverb (plainAdverb "ever") ]
        (Just (single (Understood (Relative "that")) []))
        Nothing
    )

-- | D16, HL 60.5: the antecedent understood.
heDidWhatWasRight ∷ Analysis
heDidWhatWasRight = analysisOf "He did what was right."
  ( clauseOf (single (Pronoun "He") [])
      ( partOf [ "did" ] []
          (Just (single (Understood (Noun "thing")) [ clauseOn whatWasRight ]))
          Nothing
      )
  )
  where
  whatWasRight = clauseOf (single (Relative "what") [])
    (partOf [ "was" ] [] Nothing (Just (adjectiveComplement "right")))

-- | DS03: the relative as object.
manWhomISaw ∷ Analysis
manWhomISaw = analysisOf "The man whom I saw left."
  ( clauseOf (single (Noun "man") [ Article "The", clauseOn iSawWhom ])
      (partOf [ "left" ] [] Nothing Nothing)
  )
  where
  iSawWhom = clauseOf (single (Pronoun "I") [])
    (partOf [ "saw" ] [] (Just (single (Relative "whom") [])) Nothing)

-- | DS04: the anchor beside the subject divider.
heWhoHesitates ∷ Analysis
heWhoHesitates = analysisOf "He who hesitates is lost."
  ( clauseOf (single (Pronoun "He") [ clauseOn whoHesitates ])
      (partOf [ "is", "lost" ] [] Nothing Nothing)
  )
  where
  whoHesitates = clauseOf (single (Relative "who") [])
    (partOf [ "hesitates" ] [] Nothing Nothing)

-- | DS05: a clause on a conjunct of a compound subject.
manWhoKnowsAndWoman ∷ Analysis
manWhoKnowsAndWoman = analysisOf "The man who knows and the woman agreed."
  (clauseOf subject (partOf [ "agreed" ] [] Nothing Nothing))
  where
  subject = either (refusedByMistake "a nominal") identity
    ( mkNominal
        { conjuncts: Coordinated
            { first: nounPhrase (Noun "man")
                [ Article "The", clauseOn whoKnows ]
            , rest: NonEmptyArray.singleton
                { joiner: Conjunction "and"
                , item: nounPhrase (Noun "woman") [ Article "the" ]
                }
            , correlative: Nothing
            }
        , shared: []
        }
    )
  whoKnows = clauseOf (single (Relative "who") [])
    (partOf [ "knows" ] [] Nothing Nothing)

-- | DS06: antecedents at different depths.
menWhoWroteLetters ∷ Analysis
menWhoWroteLetters = analysisOf
  "Men who wrote long letters sat on chairs that broke."
  ( clauseOf (single (Noun "Men") [ clauseOn whoWrote ])
      ( partOf [ "sat" ]
          [ phraseOn "on" (single (Noun "chairs") [ clauseOn thatBroke ]) ]
          Nothing
          Nothing
      )
  )
  where
  whoWrote = clauseOf (single (Relative "who") [])
    ( partOf [ "wrote" ] []
        (Just (single (Noun "letters") [ Adjective (plainAdjective "long") ]))
        Nothing
    )
  thatBroke = clauseOf (single (Relative "that") [])
    (partOf [ "broke" ] [] Nothing Nothing)

-- | DS07: a relative clause inside a relative clause.
dogThatBitTheMan ∷ Analysis
dogThatBitTheMan = analysisOf
  "The dog that bit the man that owns the farm ran away."
  ( clauseOf (single (Noun "dog") [ Article "The", clauseOn thatBit ])
      ( partOf [ "ran" ] [ VerbModifier.Adverb (plainAdverb "away") ] Nothing
          Nothing
      )
  )
  where
  thatBit = clauseOf (single (Relative "that") [])
    ( partOf [ "bit" ] []
        (Just (single (Noun "man") [ Article "the", clauseOn thatOwns ]))
        Nothing
    )
  thatOwns = clauseOf (single (Relative "that") [])
    ( partOf [ "owns" ] [] (Just (single (Noun "farm") [ Article "the" ]))
        Nothing
    )
