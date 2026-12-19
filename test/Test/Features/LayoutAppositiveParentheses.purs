-- | An appositive's parentheses (P2-T05 ruling 4, session ruling R1,
-- | review findings F1 and F5): its modifiers always hang between "(" and
-- | ")", and with no branch on either side the gap before "(" is exactly
-- | one measured word space.
-- |
-- | - "John, my old ex, runs." in EB Garamond: "my" and "old" reach past
-- |   "ex", and both attach after the start of "( ex" and before ")".
-- | - "The seventh letter of the alphabet, lowercase g, vanished." in EB
-- |   Garamond (review round 2, F2): the phrase under "letter" pushes the
-- |   appositive right, and "lowercase" hangs exactly as far into "( g" as
-- |   it does after a bare "John": the fit moves the label and its slant
-- |   as one. That is past the g, whose descender leaves no room under
-- |   it for a slant an em / 16 clear, but before ")".
-- | - With the fixed metric at 1600, ")" stands a word space after the
-- |   words while they cover the modifiers, and the padding, 400, after
-- |   the last attachment once the modifiers reach further.
-- | - With a space of 50 units at a 1600-unit em, whose sixteenth is
-- |   100, "( cd" starts 50 after "ab".
module Test.Features.LayoutAppositiveParentheses
  ( layoutAppositiveParenthesesSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import Data.String.CodePoints as CodePoints
import Data.String.CodeUnits as CodeUnits
import Data.Variant (Variant)
import Domain.Diagram (Apposition(..), Branch(..), Diagram, Role(..), Slot)
import Domain.Geometry (Point(..), fromInt, toBigInt)
import Domain.Grammar (Analysis)
import Domain.Grammar.Head as Head
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics, mkLength, noLength)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import JS.BigInt (BigInt)
import Test.Analyses (adjective, analysisOf, clauseOf, phrase, verb)
import Test.Deferred (deferred)
import Test.DescendersLayout (drawnWith, hangingXs, whole)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutDiagrams (clause, labelsOf, slotOf)
import Test.LayoutFixtures (laidOut)
import Test.Metrics (referenceMetrics)
import Test.NameAnalyses (possessive, withAppositive)
import Test.PhraseAnalyses (onNoun, prepPhrase)
import Domain.Grammar.Modifier (NounModifier)
import Domain.Grammar.Modifier as Modifier
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutAppositiveParenthesesSpec ∷ Spec Unit
layoutAppositiveParenthesesSpec =
  describe "Features.Layout, an appositive's parentheses" do
    it "hangs every modifier of \"my old ex\" between its parentheses"
      $ deferred \_ →
          withGaramond (garamondSettings unit) \metrics style →
            map (map (parenthesized metrics)) (drawnAll style johnMyOldEx)
              `shouldEqual` Right
                [ { attached: 2, inside: true, faults: [] } ]
    it "hangs \"lowercase\" as far into \"( g\" pushed right as not"
      $ deferred \_ →
          withGaramond (garamondSettings unit) \metrics style →
            map (map (attachedInG metrics))
              (drawnAll style seventhLetter <> drawnAll style johnG)
              `shouldEqual` Right (Array.replicate 2 gAttachment)
    it "keeps \")\" a word space after words that cover the modifiers"
      $ deferred \_ →
          -- Relative to the noun, "( cd" starts at 2880 and ends at
          -- 6720. A space puts ")" at 7680; "cd" starts 1920 into
          -- the opening label, so its sole attachment is at 4800.
          map closingAndLast (drawnWith [] (subjectOf (apposed [ "x" ])))
            `shouldEqual` Right { closing: [ whole 7680 ], last: whole 4800 }
    it "sets \")\" the padding after the last attachment beyond the words"
      $ deferred \_ →
          map closingAfterLast (drawnWith [] (subjectOf (apposed many)))
            `shouldEqual` Right { beyond: true, padded: true }
    it "leaves exactly one word space before \"(\" with no branches"
      $ deferred \_ →
          map openingGap (narrowSpaced (subjectOf (apposed [])))
            `shouldEqual` Right (whole 50)
  where
  many = [ "w", "x", "y", "z" ]

-- | "John, my old ex, runs.": "my" and "old" on "ex", the appositive of
-- | "John".
johnMyOldEx ∷ Analysis
johnMyOldEx = analysisOf "John, my old ex, runs." []
  ( clauseOf (withAppositive ex (phrase "John" [])) (verb "runs" [])
      Nothing
      []
  )
  where
  ex =
    { head: Head.Noun "ex"
    , modifiers: [ possessive (Head.Pronoun "my"), adjective "old" ]
    }

-- | Where "lowercase" attaches after the start of "( g", in EB Garamond
-- | at 1600: "( g" runs 1520, its g from 824, and the g's descender ink
-- | ends 1493 into it, so a slant an em / 16 clear of it cannot start
-- | under the g. The cap reaches left by (75 / 2) × 56 / 65. This
-- | puts the attachment at ceil(1493 + 100 + (75 / 2) × 56 / 65).
-- | The fit moves the label and its slant as one, so the
-- | offset is the same whether or not a noun's branch pushes the
-- | appositive right. Then whether it hangs before ")", and the faults.
type GAttachment =
  { offset ∷ BigInt, inside ∷ Boolean, faults ∷ Array String }

gAttachment ∷ GAttachment
gAttachment = { offset: whole 1626, inside: true, faults: [] }

-- | The attachment of the last slant after "( g" starts, relative to that
-- | start, and whether it lies before ")".
attachedInG ∷ TextMetrics → Drawing → GAttachment
attachedInG metrics drawing =
  { offset: attached - opening
  , inside: attached < startOf ")" drawing
  , faults: boundsFaults metrics drawing
      <> clearanceFaults metrics (garamondSettings unit).textGap drawing
  }
  where
  opening = startOf "( g" drawing
  attached = fromMaybe (whole 0) (Array.last (hangingXs drawing))

-- | The reviewer's sentence (P2-T05 review round 2, F2): the phrase
-- | under "letter" reaches past where "(" would stand, so the
-- | appositive is pushed right.
seventhLetter ∷ Analysis
seventhLetter = analysisOf
  "The seventh letter of the alphabet, lowercase g, vanished."
  []
  (clauseOf (withAppositive g letter) (verb "vanished" []) Nothing [])
  where
  letter = phrase "letter"
    [ Modifier.Article "The"
    , adjective "seventh"
    , onNoun (prepPhrase "of" (phrase "alphabet" [ Modifier.Article "the" ]))
    ]

-- | The same appositive after a noun with no branches.
johnG ∷ Analysis
johnG = analysisOf "John, lowercase g, vanished." []
  ( clauseOf (withAppositive g (phrase "John" [])) (verb "vanished" [])
      Nothing
      []
  )

-- | "lowercase g".
g ∷ { head ∷ Head.Head, modifiers ∷ Array NounModifier }
g = { head: Head.Noun "g", modifiers: [ adjective "lowercase" ] }

-- | How many slants hang from the line after "( ex" starts, whether each
-- | attaches after that start and before ")", and the drawing's faults.
parenthesized
  ∷ TextMetrics
  → Drawing
  → { attached ∷ Int, inside ∷ Boolean, faults ∷ Array String }
parenthesized metrics drawing =
  { attached: Array.length after
  , inside: Array.all (_ < closing) after
  , faults: boundsFaults metrics drawing
      <> clearanceFaults metrics (garamondSettings unit).textGap drawing
  }
  where
  opening = startOf "( ex" drawing
  closing = startOf ")" drawing
  after = Array.filter (_ > opening) (hangingXs drawing)

-- | Where ")" starts and the last slant attaches, relative to the noun.
closingAndLast ∷ Drawing → { closing ∷ Array BigInt, last ∷ BigInt }
closingAndLast drawing =
  { closing: map (relative <<< xOf <<< _.start)
      (Array.filter (_.text >>> eq ")") (labelsOf drawing))
  , last: relative (lastAttachment drawing)
  }
  where
  relative x = x - startOf "ab" drawing

-- | "( cd" advances 3840 and the space adds 960. The attachment plus
-- | padding must pass that floor, relative to the opening label, and
-- | the closing parenthesis must stand exactly at the padded attachment.
closingAfterLast ∷ Drawing → { beyond ∷ Boolean, padded ∷ Boolean }
closingAfterLast drawing =
  { beyond: lastAttachment drawing + whole 400 > startOf "( cd" drawing
      + whole (3840 + 960)
  , padded: startOf ")" drawing == lastAttachment drawing + whole 400
  }

lastAttachment ∷ Drawing → BigInt
lastAttachment drawing = fromMaybe (whole 0) (Array.last (hangingXs drawing))

-- | How far "( cd" starts after "ab" ends: the two labels' starts,
-- | less the 2 code points of "ab" at 960 each. G2d can move both.
openingGap ∷ Drawing → BigInt
openingGap drawing = startOf "( cd" drawing - startOf "ab" drawing
  - whole (2 * 960)

-- | Where the label with the text starts, or 0 when there is none.
startOf ∷ String → Drawing → BigInt
startOf text drawing = fromMaybe (whole 0)
  (xOf <<< _.start <$> Array.find (_.text >>> eq text) (labelsOf drawing))

-- | The diagram drawn with the fixed metric at 1600, but a space that
-- | advances 50: less than the em / 16 of 100.
narrowSpaced ∷ Diagram → Either String Drawing
narrowSpaced diagram = styled >>= flip laidOut diagram
  where
  styled = lmap show checked
  checked =
    mkStyle narrowSpace (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style

-- | The fixed metric at 1600 with each space advancing 50 and every other
-- | code point 960.
narrowSpace ∷ TextMetrics
narrowSpace = referenceMetrics { advance = advanceOf }
  where
  advanceOf text = Right (lengthOf (50 * spaces text + 960 * others text))
  spaces text =
    Array.length (Array.filter (eq ' ') (CodeUnits.toCharArray text))
  others text = CodePoints.length text - spaces text
  lengthOf count = fromMaybe noLength (mkLength (fromInt count))

-- | "ab" with an appositive "cd" and the slants given under it.
apposed ∷ Array String → Slot
apposed modifiers = (slotOf "ab" [])
  { appositive = Just $ SimpleApposition
      { words: NonEmptyArray.singleton "cd", branches: map slant modifiers }
  }
  where
  slant modifier = Slant { role: Secondary, word: modifier, dependents: [] }

-- | "v" after a subject slot.
subjectOf ∷ Slot → Diagram
subjectOf subject = clause subject (slotOf "v" []) []

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x
