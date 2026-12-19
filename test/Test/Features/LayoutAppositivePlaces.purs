-- | Appositives wherever a noun phrase stands on a level line, their
-- | label's descenders, and possessives' legs (P2-T05 rulings 3 to 5),
-- | with the fixed metric and the reference settings at 1600.
-- |
-- | - An appositive on a direct object, on a phrase's object and on a
-- |   fork's conjunct draws its label, with no bounds or clearance fault.
-- | - A slant under the appositive clears a descender planted in its word
-- |   and in "(": each moves it on from where it hangs with no ink. Ink
-- |   planted under ")" moves ")" on instead, since it stands after the
-- |   slants (session ruling R1).
-- | - A possessive's possessive, a possessive's article and a
-- |   possessive's adjective's adverb each hang from a parallel slant on a
-- |   level leg, as a modifier of a modifier does (P2-T02), never from the
-- |   noun's line.
module Test.Features.LayoutAppositivePlaces
  ( layoutAppositivePlacesSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Tuple (Tuple)
import Domain.Diagram (Apposition(..), Branch(..), Diagram, Role(..))
import Domain.Geometry (Point(..), Units, fromInt, toBigInt)
import JS.BigInt (BigInt)
import Domain.Primitive (Drawing)
import Domain.Grammar (Analysis, Sentence(..), simplePredicate)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (AdjectivePhrase(..))
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.Possessive (PossessiveModifier(PossessiveAdjective))
import Effect.Aff (Aff)
import Features.Layout.Style (Settings, settingsAt)
import Test.Analyses (adverbPhrase, analysisOf, clauseOf, phrase, verb)
import Test.Compounds (conjunction, coordinatedOf, nominalOf, partOf)
import Test.Deferred (deferred)
import Test.DescendersLayout (drawnWith, faultsOf, hangingXs, ink, whole)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutDiagrams (clause, labelsOf, slotOf)
import Test.LayoutFixtures (drawn)
import Test.LayoutLegChecks (hangsByLeg, onSlotStretch)
import Test.Metrics (Ink, referenceMetrics)
import Test.NameAnalyses
  ( aFoolsBolt
  , johnTheDisciple
  , possessiveWith
  , withAppositive
  )
import Test.PhraseAnalyses (onVerb, prepPhrase)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual, shouldNotEqual)

layoutAppositivePlacesSpec ∷ Spec Unit
layoutAppositivePlacesSpec =
  describe "Features.Layout, appositives in place and possessives' legs" do
    it "draws an appositive on a direct object, a phrase's object, a conjunct"
      $ deferred \_ →
          map checked [ onObject, onPhraseObject, onConjunct ]
            `shouldEqual` Array.replicate 3
              (Right [ { label: true, faults: [] } ])
    it "moves a slant under the appositive clear of a g in its word"
      $ deferred \_ → clearsInk [ ink "g" 0 960 ] (appositiveOn "g")
    it "moves a slant under the appositive clear of ink under \"(\""
      $ deferred \_ → clearsInk [ ink "(" 0 2500 ] (appositiveOn "cd")
    it "moves \")\" on clear of the appositive's slant under its ink"
      $ deferred \_ → do
          -- Relative to the noun, ")" starts at 7680, a space after
          -- "( cd". Ink reaching 3500 back lies over the original
          -- attachment at 4800, so the parenthesis moves on before
          -- the groups are centered in their stretch.
          faultsOf closingInk (appositiveOn "cd") `shouldEqual` Right []
          map closingX (drawnWith closingInk (appositiveOn "cd"))
            `shouldNotEqual` map closingX (drawnWith [] (appositiveOn "cd"))
          map closingX (drawnWith [] (appositiveOn "cd"))
            `shouldEqual` Right [ whole 7680 ]
    it "hangs a possessive's possessive and article by legs" $ deferred \_ → do
      legsIn johnTheDisciple "his" "Master's" `shouldEqual` Right [ true ]
      legsIn aFoolsBolt "A" "fool's" `shouldEqual` Right [ true ]
      onLineIn johnTheDisciple "his" "breast" `shouldEqual` Right [ false ]
    it "hangs a possessive's adjective's adverb by a leg from the adjective"
      $ deferred \_ →
          -- In EB Garamond, as P2-T02 checks "still" on "more" on
          -- "rapidly": a grandchild's leg as that tranche draws it.
          withGaramond (garamondSettings unit) \_ style →
            map (map (grandchildLegs (garamondSettings unit).textGap))
              (drawnAll style veryOldMans)
              `shouldEqual` Right [ { old: true, very: true } ]

-- | Ink under ")" reaching 3500 back from its origin.
closingInk ∷ Array (Tuple String Ink)
closingInk = [ ink ")" (-3500) 0 ]

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

-- | Where each ")" starts relative to the noun's start.
closingX ∷ Drawing → Array BigInt
closingX drawing = map relative
  (Array.filter (_.text >>> eq ")") (labelsOf drawing))
  where
  noun = Array.head (Array.filter (_.text >>> eq "ab") (labelsOf drawing))
  start = fromMaybe zero (map (xOf <<< _.start) noun)
  relative label = xOf label.start - start

-- | Whether "old" hangs by a leg from "man's", and "very" from "old".
grandchildLegs ∷ Units → Drawing → { old ∷ Boolean, very ∷ Boolean }
grandchildLegs gap drawing =
  { old: hangsByLeg gap drawing "old" "men's"
  , very: hangsByLeg gap drawing "Very" "old"
  }

-- | The reference settings at 1600.
reference ∷ Unit → Settings
reference _ = settingsAt (fromInt 1600)

-- | Whether each drawing writes an appositive label, and its faults.
checked
  ∷ Analysis
  → Either String (Array { label ∷ Boolean, faults ∷ Array String })
checked analysis = map (map labelAndFaults) (drawn (reference unit) analysis)
  where
  labelAndFaults drawing =
    { label: Array.any isAppositiveLabel (labelsOf drawing)
    , faults: boundsFaults referenceMetrics drawing
        <> clearanceFaults referenceMetrics (reference unit).textGap drawing
    }
  isAppositiveLabel label = label.text == "( victor"

-- | No fault with the ink planted, and the appositive's slant somewhere
-- | else than with no ink.
clearsInk ∷ Array (Tuple String Ink) → Diagram → Aff Unit
clearsInk inks diagram = do
  faultsOf inks diagram `shouldEqual` Right []
  map hangingXs (drawnWith inks diagram)
    `shouldNotEqual` map hangingXs (drawnWith [] diagram)

-- | Whether, in each drawing, the first word hangs by a leg from the
-- | second's slant.
legsIn ∷ Analysis → String → String → Either String (Array Boolean)
legsIn analysis dependent principal =
  map (map legged) (drawn (reference unit) analysis)
  where
  legged drawing =
    hangsByLeg (reference unit).textGap drawing dependent principal

-- | Whether, in each drawing, the word hangs from the line of the slot
-- | holding the other.
onLineIn ∷ Analysis → String → String → Either String (Array Boolean)
onLineIn analysis dependent word = map (map onLine)
  (drawn (reference unit) analysis)
  where
  onLine drawing = onSlotStretch (reference unit).textGap drawing dependent
    word

-- | "ab" with an appositive of the word given, "m" hanging under it.
appositiveOn ∷ String → Diagram
appositiveOn word = clause subject (slotOf "v" []) []
  where
  subject = (slotOf "ab" [])
    { appositive = Just $ SimpleApposition
        { words: NonEmptyArray.singleton word, branches: [ slant "m" ] }
    }
  slant modifier = Slant { role: Secondary, word: modifier, dependents: [] }

-- | "the victor", an appositive.
victor ∷ { head ∷ Head.Head, modifiers ∷ Array Modifier.NounModifier }
victor = { head: Head.Noun "victor", modifiers: [ Modifier.Article "the" ] }

-- | "Love conquers Death, the victor."
onObject ∷ Analysis
onObject = analysisOf "Love conquers Death, the victor." []
  ( clauseOf (phrase "Love" []) (verb "conquers" [])
      (Just (withAppositive victor (phrase "Death" [])))
      []
  )

-- | "Love lives in Death, the victor."
onPhraseObject ∷ Analysis
onPhraseObject = analysisOf "Love lives in Death, the victor." []
  ( clauseOf (phrase "Love" []) (verb "lives" []) Nothing
      [ onVerb (prepPhrase "in" (withAppositive victor (phrase "Death" []))) ]
  )

-- | "Death, the victor, and Love wept."
onConjunct ∷ Analysis
onConjunct = analysisOf "Death, the victor, and Love wept." []
  ( SimpleSentence
      { subject: nominalOf
          ( coordinatedOf Nothing (withAppositive victor (phrase "Death" []))
              (NonEmptyArray.singleton (conjunction "and" (phrase "Love" [])))
          )
          []
      , predicate: simplePredicate
          ( partOf { words: NonEmptyArray.singleton "wept", modifiers: [] }
              Nothing
          )
      }
  )

-- | "Very old men's hats fell.": "old" on "men's", "Very" on "old". A
-- | possessive with one modifier, so that no sibling's slant stands on
-- | the same line as "old"'s, which `ownSlant` could not tell apart.
veryOldMans ∷ Analysis
veryOldMans = analysisOf "Very old men's hats fell." []
  (clauseOf (phrase "hats" [ menS ]) (verb "fell" []) Nothing [])
  where
  menS = possessiveWith (Head.Noun "men's")
    [ PossessiveAdjective
        (AdjectivePhrase { word: "old", modifiers: [ adverbPhrase "Very" [] ] })
    ]
