-- | Names, possessives and appositives built by hand (P2-T05): builders,
-- | and the reference analyses of the Phase 2 corpus rows C10, C20 to C22
-- | and C24 to C26 (`docs/corpus/phase-2.md`), from HL Lessons 14, 17 and
-- | 33.
module Test.NameAnalyses
  ( name
  , nameHead
  , possessive
  , possessiveWith
  , withAppositive
  , bodyOfNapoleon
  , elizabethsFavorite
  , stPaulTheApostle
  , johnTheDisciple
  , aFoolsBolt
  , kingJamessTranslation
  , charterOak
  , elizabethsFavoriteSailed
  , hisMastersBreast
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), fromMaybe')
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Head (Head)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( Appositive(..)
  , AppositivePhrase
  , NounModifier
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.Possessive (PossessiveModifier(..))
import Domain.Grammar.Possessive as Possession
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.Word (NameWord, mkNameWord)
import Partial.Unsafe (unsafeCrashWith)
import Test.Analyses
  ( adjective
  , adverb
  , analysisOf
  , clauseOf
  , phrase
  , verb
  )
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase)

-- | A name of the words given, as a head.
nameHead ∷ String → Array String → Head
nameHead first rest =
  Head.Name (map nameWordOf (NonEmptyArray.cons' first rest))

-- | The text as a word of a name, which the test knows it to be.
nameWordOf ∷ String → NameWord
nameWordOf text = fromMaybe' notAWord (mkNameWord text)
  where
  notAWord _ = unsafeCrashWith ("a test built a name word: " <> show text)

-- | A noun phrase headed by a name, with the modifiers given.
name ∷ String → Array String → Array NounModifier → NounPhrase
name first rest modifiers =
  { head: nameHead first rest, modifiers, appositive: Nothing }

-- | A possessive of the head given that nothing modifies.
possessive ∷ Head → NounModifier
possessive head = possessiveWith head []

-- | A possessive of the head given with its modifiers.
possessiveWith ∷ Head → Array PossessiveModifier → NounModifier
possessiveWith head modifiers =
  Modifier.Possessive (Possession.Possessive { head, modifiers })

-- | The noun phrase with the appositive given.
withAppositive ∷ AppositivePhrase → NounPhrase → NounPhrase
withAppositive appositive phrase =
  phrase { appositive = Just (SimpleAppositive appositive) }

-- | C10, HL 17.14: "St. Helena", a name with its abbreviation period, as
-- | the object of "from".
bodyOfNapoleon ∷ Analysis
bodyOfNapoleon = analysisOf
  "The body of the great Napoleon was carried back from St. Helena to France."
  []
  ( clauseOf
      ( phrase "body"
          [ Modifier.Article "The"
          , onNoun
              ( prepPhrase "of"
                  ( phrase "Napoleon"
                      [ Modifier.Article "the", adjective "great" ]
                  )
              )
          ]
      )
      (verb "was" [ "carried" ])
      Nothing
      [ adverb "back"
      , onVerb (prepPhrase "from" (name "St." [ "Helena" ] []))
      , onVerb (prepPhrase "to" (phrase "France" []))
      ]
  )

-- | C20, HL 33.1: "Elizabeth's" on "favorite", "Raleigh" its appositive,
-- | and "James I" a name.
elizabethsFavorite ∷ Analysis
elizabethsFavorite = analysisOf
  "Elizabeth's favorite, Raleigh, was beheaded by James I."
  []
  ( clauseOf
      ( withAppositive { head: Head.Noun "Raleigh", modifiers: [] }
          (phrase "favorite" [ possessive (Head.Noun "Elizabeth's") ])
      )
      (verb "was" [ "beheaded" ])
      Nothing
      [ onVerb (prepPhrase "by" (name "James" [ "I" ] [])) ]
  )

-- | C21, HL 33.3: "St. Paul" with "the apostle" as its appositive.
stPaulTheApostle ∷ Analysis
stPaulTheApostle = analysisOf
  "St. Paul, the apostle, was beheaded in the reign of Nero."
  []
  ( clauseOf
      ( withAppositive
          { head: Head.Noun "apostle", modifiers: [ Modifier.Article "the" ] }
          (name "St." [ "Paul" ] [])
      )
      (verb "was" [ "beheaded" ])
      Nothing
      [ onVerb
          ( prepPhrase "in"
              ( phrase "reign"
                  [ Modifier.Article "the"
                  , onNoun (prepPhrase "of" (phrase "Nero" []))
                  ]
              )
          )
      ]
  )

-- | C22, HL 33.14: "the beloved disciple" as the appositive of "John",
-- | and "his" on "Master's" on "breast".
johnTheDisciple ∷ Analysis
johnTheDisciple = analysisOf
  "John, the beloved disciple, lay on his Master's breast."
  []
  ( clauseOf
      ( withAppositive
          { head: Head.Noun "disciple"
          , modifiers: [ Modifier.Article "the", adjective "beloved" ]
          }
          (phrase "John" [])
      )
      (verb "lay" [])
      Nothing
      [ onMastersBreast ]
  )

-- | The gallery's possessive: "Elizabeth's favorite sailed."
elizabethsFavoriteSailed ∷ Analysis
elizabethsFavoriteSailed = analysisOf "Elizabeth's favorite sailed." []
  ( clauseOf (phrase "favorite" [ possessive (Head.Noun "Elizabeth's") ])
      (verb "sailed" [])
      Nothing
      []
  )

-- | The gallery's possessive of a possessive: "John lay on his Master's
-- | breast."
hisMastersBreast ∷ Analysis
hisMastersBreast = analysisOf "John lay on his Master's breast." []
  (clauseOf (phrase "John" []) (verb "lay" []) Nothing [ onMastersBreast ])

-- | "on his Master's breast": "his" on "Master's" on "breast".
onMastersBreast ∷ VerbModifier
onMastersBreast = onVerb
  ( prepPhrase "on"
      ( phrase "breast"
          [ possessiveWith (Head.Noun "Master's")
              [ NestedPossessive
                  ( Possession.Possessive
                      { head: Head.Pronoun "his", modifiers: [] }
                  )
              ]
          ]
      )
  )

-- | C24, HL 33.4: "A" on "fool's" on "bolt".
aFoolsBolt ∷ Analysis
aFoolsBolt = analysisOf "A fool's bolt is soon shot." []
  ( clauseOf
      ( phrase "bolt"
          [ possessiveWith (Head.Noun "fool's") [ PossessiveArticle "A" ] ]
      )
      (verb "is" [ "shot" ])
      Nothing
      [ adverb "soon" ]
  )

-- | C25, HL 33.2: "King James's", a possessive name, and "Tyndale's".
kingJamessTranslation ∷ Analysis
kingJamessTranslation = analysisOf
  ( "The best features of King James's translation of the Bible are "
      <> "derived from Tyndale's version."
  )
  []
  ( clauseOf
      ( phrase "features"
          [ Modifier.Article "The"
          , adjective "best"
          , onNoun (prepPhrase "of" translation)
          ]
      )
      (verb "are" [ "derived" ])
      Nothing
      [ onVerb
          ( prepPhrase "from"
              (phrase "version" [ possessive (Head.Noun "Tyndale's") ])
          )
      ]
  )
  where
  translation = phrase "translation"
    [ possessive (nameHead "King" [ "James's" ])
    , onNoun (prepPhrase "of" (phrase "Bible" [ Modifier.Article "the" ]))
    ]

-- | C26, HL 14.2: "Charter Oak", a name, as the subject.
charterOak ∷ Analysis
charterOak = analysisOf "The old, historic Charter Oak was blown down." []
  ( clauseOf
      ( name "Charter" [ "Oak" ]
          [ Modifier.Article "The", adjective "old", adjective "historic" ]
      )
      (verb "was" [ "blown" ])
      Nothing
      [ adverb "down" ]
  )
