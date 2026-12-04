-- | Prepositional phrases built by hand (P2-T03): builders, and the
-- | reference analyses of the Phase 2 corpus rows C05 to C09
-- | (`docs/corpus/phase-2.md`), from HL Lesson 17.
module Test.PhraseAnalyses
  ( prepPhrase
  , prepPhraseWith
  , onNoun
  , onVerb
  , pitchOfTheNote
  , diedIntoNoon
  , onlyInTheAtmosphere
  , justBelowTheFalls
  , observatoryInEurope
  , birdsOverHills
  , birdsAlongsidePond
  , birdsAlongsideBarePond
  , the
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( AdverbPhrase
  , NounModifier
  , PrepPhrase(..)
  , singleNominal
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Analyses
  ( adjective
  , adverb
  , adverbPhrase
  , analysisOf
  , clauseOf
  , phrase
  , verb
  )

-- | A phrase's preposition, the adverbs that modify it, and the adverbs
-- | that modify the whole phrase.
type PhraseWords =
  { preposition ∷ String
  , ofPreposition ∷ Array AdverbPhrase
  , ofPhrase ∷ Array AdverbPhrase
  }

-- | A phrase that no adverb modifies.
prepPhrase ∷ String → NounPhrase → PrepPhrase
prepPhrase preposition object = prepPhraseWith words object
  where
  words = { preposition, ofPreposition: [], ofPhrase: [] }

-- | A phrase with the adverbs of its preposition and of the whole phrase.
prepPhraseWith ∷ PhraseWords → NounPhrase → PrepPhrase
prepPhraseWith words object = PrepPhrase
  { preposition: { word: words.preposition, modifiers: words.ofPreposition }
  , object: singleNominal object
  , phraseModifiers: words.ofPhrase
  }

-- | A phrase modifying a noun.
onNoun ∷ PrepPhrase → NounModifier
onNoun = Modifier.Prepositional

-- | A phrase modifying a verb.
onVerb ∷ PrepPhrase → VerbModifier
onVerb = VerbModifier.Prepositional

-- | C05, HL 17.1: "of the musical note" on "pitch", "upon the rapidity"
-- | on "depends", and "of vibration" nested on "rapidity".
pitchOfTheNote ∷ Analysis
pitchOfTheNote = analysisOf sentence [] clause
  where
  clause = clauseOf subject depends Nothing [ upon ]
  sentence = "The pitch of the musical note depends upon the rapidity of "
    <> "vibration."
  subject = phrase "pitch" [ the "The", onNoun (prepPhrase "of" note) ]
  note = phrase "note" [ the "the", adjective "musical" ]
  depends = verb "depends" []
  upon = onVerb (prepPhrase "upon" rapidity)
  rapidity = phrase "rapidity" [ the "the", onNoun ofVibration ]
  ofVibration = prepPhrase "of" (phrase "vibration" [])

-- | C06, HL 17.5: "into silent noon" on "died".
diedIntoNoon ∷ Analysis
diedIntoNoon = analysisOf sentence [] (clauseOf subject died Nothing [ into ])
  where
  sentence = "The breezy morning died into silent noon."
  subject = phrase "morning" [ the "The", adjective "breezy" ]
  died = verb "died" []
  into = onVerb (prepPhrase "into" (phrase "noon" [ adjective "silent" ]))

-- | C07, HL 17.8: "only" modifies the whole phrase "in the atmosphere of
-- | freedom", whose object carries the nested "of freedom".
onlyInTheAtmosphere ∷ Analysis
onlyInTheAtmosphere = analysisOf sentence [] clause
  where
  sentence = "Genius can breathe freely only in the atmosphere of freedom."
  clause = clauseOf genius canBreathe Nothing [ adverb "freely", onlyIn ]
  genius = phrase "Genius" []
  canBreathe = verb "can" [ "breathe" ]
  onlyIn = onVerb (prepPhraseWith inWords atmosphere)
  inWords = { preposition: "in", ofPreposition: [], ofPhrase: [ only ] }
  only = adverbPhrase "only" []
  atmosphere = phrase "atmosphere" [ the "the", onNoun ofFreedom ]
  ofFreedom = prepPhrase "of" (phrase "freedom" [])

-- | C08, HL 17.9: "just" modifies the preposition "below" alone; two
-- | phrases on the verb; "Suspension" and "Niagara" as attributive nouns.
justBelowTheFalls ∷ Analysis
justBelowTheFalls = analysisOf sentence [] clause
  where
  sentence = "The Suspension Bridge is stretched across the Niagara river "
    <> "just below the Falls."
  clause = clauseOf bridge isStretched Nothing [ across, justBelow ]
  bridge = phrase "Bridge" [ the "The", Modifier.AttributiveNoun "Suspension" ]
  isStretched = verb "is" [ "stretched" ]
  across = onVerb (prepPhrase "across" river)
  river = phrase "river" [ the "the", Modifier.AttributiveNoun "Niagara" ]
  justBelow = onVerb (prepPhraseWith belowWords falls)
  belowWords = { preposition: "below", ofPreposition: [ just ], ofPhrase: [] }
  just = adverbPhrase "just" []
  falls = phrase "Falls" [ the "the" ]

-- | C09, HL 17.12: "in Europe" on the subject, "at Seville" and "by the
-- | Saracens" on the verb.
observatoryInEurope ∷ Analysis
observatoryInEurope = analysisOf sentence [] clause
  where
  sentence = "The first astronomical observatory in Europe was erected at "
    <> "Seville by the Saracens."
  clause = clauseOf observatory wasErected Nothing [ atSeville, bySaracens ]
  observatory = phrase "observatory" describing
  describing = [ the "The", first, astronomical, inEurope ]
  first = adjective "first"
  astronomical = adjective "astronomical"
  inEurope = onNoun (prepPhrase "in" (noun "Europe"))
  wasErected = verb "was" [ "erected" ]
  atSeville = onVerb (prepPhrase "at" (noun "Seville"))
  bySaracens = onVerb (prepPhrase "by" (phrase "Saracens" [ the "the" ]))
  noun word = { head: Head.Noun word, modifiers: [], appositive: Nothing }

-- | "Birds fly over hills.": one phrase on the verb, whose object has no
-- | modifiers (review round 1, F1).
-- | "Birds fly alongside the blue pond.": one phrase on the verb, whose
-- | object's modifiers widen its slot (review round 2, F2).
birdsAlongsidePond ∷ Analysis
birdsAlongsidePond = analysisOf sentence [] clause
  where
  sentence = "Birds fly alongside the blue pond."
  clause = clauseOf (phrase "Birds" []) (verb "fly" []) Nothing [ alongside ]
  alongside = onVerb (prepPhrase "alongside" pond)
  pond = phrase "pond" [ the "the", adjective "blue" ]

-- | The same with the pond's modifiers removed (review round 3, F1).
birdsAlongsideBarePond ∷ Analysis
birdsAlongsideBarePond = analysisOf sentence [] clause
  where
  sentence = "Birds fly alongside pond."
  clause = clauseOf (phrase "Birds" []) (verb "fly" []) Nothing [ alongside ]
  alongside = onVerb (prepPhrase "alongside" (phrase "pond" []))

birdsOverHills ∷ Analysis
birdsOverHills = analysisOf "Birds fly over hills." [] clause
  where
  clause = clauseOf (phrase "Birds" []) (verb "fly" []) Nothing [ over ]
  over = onVerb (prepPhrase "over" (phrase "hills" []))

-- | An article.
the ∷ String → NounModifier
the = Modifier.Article
