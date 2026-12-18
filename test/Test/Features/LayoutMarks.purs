-- | Read the G2b print marks from primitives at production precision.
module Test.Features.LayoutMarks (layoutMarksSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either, note)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Variant (Variant)
import Domain.Diagram (Branch(..), Diagram(..), Divider(..), Part(..), Role(..))
import Domain.Geometry (Offset(..), Point, displace, fromInt)
import Domain.Primitive (Drawing, Label, Pattern(..), Segment, strokePattern)
import Domain.TextMetrics (TextMetrics, mkLength)
import Effect.Aff (Aff)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Features.LayoutDividerMarks (dividers, heights)
import Test.DrawingChecks (clearanceFaults)
import Test.ForkReading (labelNamed, xOf, yOf)
import Test.LayoutDiagrams (isLevel, isSlantedLabel, segmentsOf, slotOf)
import Test.LayoutFixtures (laidOut)
import Test.Metrics (advanceIn, fixedMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutMarksSpec ∷ Spec Unit
layoutMarksSpec = describe "G2b print marks at 16000 units per em" do
  it "uses an exact 1500-unit edge gap on heavy, light and slanted lines"
    $ deferred \_ → do
        withMarks metric (modified Primary) (gaps (whole 750))
        withMarks metric (modified Secondary) (gaps (whole 375))
  it "starts a modifier from the lower edge or from its leg corner"
    $ deferred \_ → withMarks metric nested \drawing → do
        readSlant drawing "bright" \reading →
          nearest (whole 750) 11200 reading `shouldEqual` true
        readSlant drawing "very" \reading → do
          nearest zero 11200 reading `shouldEqual` true
          let shifted = movedOneStep reading
          nearest zero 11200 shifted `shouldEqual` false
          shifted.normal `shouldEqual` reading.normal
  it "keeps heavy and light slanted words clear" $ deferred \_ →
    withMarks metric mixed \drawing →
      clearanceFaults metric (fromInt 2250) drawing `shouldEqual` []
  it "ends the modifier at the first whole step past its advance and tail"
    $ deferred \_ → withMarks metric (modified Primary) \drawing →
        readSlant drawing "bright" (checkEnd metric 11200)
  it "places an ordinary preposition and joins its object at the first step"
    $ deferred \_ → withMarks metric (sentence Primary [ phrase ]) \drawing →
        readSlant drawing "on" \reading →
          either fail (atJunction reading (whole 750) 11200)
            (objectLine drawing)
  it "measures the joined preposition from the lower edge of the dash"
    $ deferred \_ → withMarks metric joined \drawing →
        readSlant drawing "on" \reading →
          either fail (fromDash drawing reading 11200) (findDash drawing)
  it "takes the first step clearing a deeper descent" $ deferred \_ →
    withMarks deep (modified Primary) \drawing →
      readSlant drawing "bright" (clearsAtFirst 11200 (24000 - 2250 + 1000))
  it "takes the first step clearing the stroke with a higher ascent"
    $ deferred \_ → withMarks high (modified Primary) \drawing →
        readSlant drawing "bright" (clearsAtFirst 32000 750)
  it "rescales divider edges and the modifier when only the tall letter changes"
    $ deferred \_ → do
        withMarks metric (dividers Primary) (heights 750 7280 8624 10175)
        withMarks metric (dividers Secondary) (heights 375 7280 8624 9790)
        withMarks taller (dividers Primary) (heights 750 9100 10780 12485)
        withMarks taller (modified Primary) \drawing →
          readSlant drawing "bright" \reading → do
            nearest (whole 750) 14000 reading `shouldEqual` true
            checkEnd taller 14000 reading
        withMarks taller joined \drawing →
          readSlant drawing "on" \reading →
            either fail (fromDash drawing reading 14000) (findDash drawing)
  where
  metric = fixedMetrics 16000
  taller = metric { tallLetter = lengthAt 14000 }
  deep = metric { descent = lengthAt 24000 }
  high = metric { ascent = lengthAt 32000 }
  lengthAt units = fromMaybe metric.tallLetter (mkLength (fromInt units))
  modified role = sentence role [ modifier "bright" [] ]
  mixed = sentence Primary
    [ Slant { role: Primary, word: "extraordinarily", dependents: [] }
    , modifier "bright" []
    ]
  nested = sentence Primary [ modifier "bright" [ modifier "very" [] ] ]
  fromDash drawing reading tall dash = do
    let edge = yOf dash.from + whole 375 - yOf reading.carrier.from
    either fail (atJunction reading edge tall) (objectLine drawing)
    strokePattern dash.stroke `shouldEqual` Dashed
      { on: fromInt (58 * tall / 100), off: fromInt (27 * tall / 100) }
  atJunction reading edge tall line = do
    checkPhrase edge tall reading line.from
    let run = xOf line.from - xOf reading.carrier.from
    let fall = yOf line.from - yOf reading.carrier.from
    ( whole 56 * run == whole 33 * fall && yOf line.from < yOf
        reading.carrier.to
    )
      `shouldEqual` true

sentence ∷ Role → Array Branch → Diagram
sentence role branches = ClauseDiagram
  { role
  , first: Plain ((slotOf "stone" []) { branches = branches })
  , rest:
      [ { divider: SubjectPredicate role, slot: Plain (slotOf "rests" []) } ]
  }

modifier ∷ String → Array Branch → Branch
modifier word dependents = Slant { role: Secondary, word, dependents }

phrase ∷ Branch
phrase = Phrase
  { role: Secondary
  , preposition: "on"
  , object: Plain (slotOf "sand" [])
  , dependents: []
  , phraseDependents: []
  }

joined ∷ Diagram
joined = sentence Primary
  [ Coordination
      { role: Secondary
      , joinerRole: Connector
      , first: modifier "still" []
      , rest: NonEmptyArray.singleton
          { joiner: "and", branch: phrase }
      }
  ]

withMarks ∷ TextMetrics → Diagram → (Drawing → Aff Unit) → Aff Unit
withMarks metrics diagram check = either fail check do
  style ← lmap show checked
  laidOut style diagram
  where
  checked =
    mkStyle metrics (settingsAt (fromInt 16000))
      ∷ Either (Variant (StyleErrors ())) Style

type Reading =
  { label ∷ Label, carrier ∷ Segment, along ∷ BigInt, normal ∷ BigInt }

readSlant ∷ Drawing → String → (Reading → Aff Unit) → Aff Unit
readSlant drawing word check = either fail check do
  label ← note ("missing slanted label " <> word) (labelNamed word drawing)
  unless (isSlantedLabel label) (Left "slanted label has the wrong direction")
  segment ← note ("missing slant for " <> word)
    (Array.find (carries label) (segmentsOf drawing))
  pure
    { label
    , carrier: segment
    , along: alongAt segment.from label.start
    , normal: normalAt segment label
    }
  where
  carries label segment =
    alongAt segment.from segment.to >=
      alongAt segment.from label.start
      && normalAt segment label == whole (65 * 1875)
      && whole 56 * (xOf segment.to - xOf segment.from)
        == whole 33 * (yOf segment.to - yOf segment.from)

alongAt ∷ Point → Point → BigInt
alongAt start end = whole 33 * (xOf end - xOf start) + whole 56 *
  (yOf end - yOf start)

normalAt ∷ Segment → Label → BigInt
normalAt segment label =
  whole 56 * (xOf label.start - xOf segment.from)
    - whole 33 * (yOf label.start - yOf segment.from)

movedOneStep ∷ Reading → Reading
movedOneStep reading = reading
  { label = moved
  , normal = normalAt reading.carrier moved
  , along = alongAt reading.carrier.from moved.start
  }
  where
  moved = reading.label { start = displace reading.label.start offset }
  offset = Offset { x: fromInt 33, y: fromInt 56 }

whole ∷ Int → BigInt
whole = BigInt.fromInt

step ∷ BigInt
step = BigInt.fromInt 4225

nearest ∷ BigInt → Int → Reading → Boolean
nearest edge distance reading =
  whole 2 * abs
    (whole 56 * (reading.along - whole (65 * distance)) - step * edge)
    <= whole 56 * step
  where
  abs value = max value (negate value)

checkEnd ∷ TextMetrics → Int → Reading → Aff Unit
checkEnd metric tall reading = either fail check
  (note "no advance" (advanceIn metric reading.label.text))
  where
  check advance = do
    let
      tail = whole 100 * (end - reading.along - whole 65 * advance) - whole
        (65 * 46 * tall)
    (tail >= zero && tail < whole 100 * step) `shouldEqual` true
  end = alongAt reading.carrier.from reading.carrier.to

checkPhrase ∷ BigInt → Int → Reading → Point → Aff Unit
checkPhrase edge tall reading junction = do
  nearest edge (17 * tall / 10) reading `shouldEqual` true
  (left >= zero && left < whole 56 * step) `shouldEqual` true
  where
  end = alongAt reading.carrier.from junction
  margin = 19200 + 13 * tall / 10
  left = whole 56 * (end - reading.along - whole (65 * margin))
    - step * whole 375

objectLine ∷ Drawing → Either String Segment
objectLine drawing = do
  object ← note "missing object label" (labelNamed "sand" drawing)
  note "missing object line" (Array.find (holds object) (segmentsOf drawing))
  where
  holds object line = isLevel line
    && yOf line.from == yOf object.start + whole 1875
    && xOf line.from < xOf object.start
    && xOf line.to > xOf object.start

findDash ∷ Drawing → Either String Segment
findDash drawing = note "missing horizontal dash"
  (Array.find dashed (segmentsOf drawing))
  where
  dashed stroke = isLevel stroke && strokePattern stroke.stroke /= Solid

clearsAtFirst ∷ Int → Int → Reading → Aff Unit
clearsAtFirst above floor reading = do
  (height >= whole (65 * floor)) `shouldEqual` true
  (height - whole (65 * 56) < whole (65 * floor)) `shouldEqual` true
  where
  height = whole 65 * (yOf reading.label.start - yOf reading.carrier.from)
    - whole (33 * above)

gaps ∷ BigInt → Drawing → Aff Unit
gaps edge drawing = do
  map (negate <<< yOf <<< _.start) (labelNamed "stone" drawing)
    `shouldEqual` Just (whole 1500 + edge)
  readSlant drawing "bright" \reading → reading.normal `shouldEqual` whole
    (65 * 1875)
