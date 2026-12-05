-- | Ways to damage a CoNLL-U text for the bridge's totality property
-- | (P2-T06, Tests): a head out of range, on itself or not a number, a
-- | field emptied, two rows swapped, a second sentence, a second text, a
-- | range row, an empty node, or a row of tabs; or none at all.
module Test.Conllu.Damages (damages) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (fromMaybe)
import Data.String (Pattern(..), joinWith, split)
import Test.QuickCheck.Gen (Gen, chooseInt)

-- | The index of HEAD among a row's fields.
headField ∷ Int
headField = 6

-- | How many fields a word row has.
fieldCount ∷ Int
fieldCount = 10

-- | Each way the text may be damaged, and leaving it whole.
damages ∷ NonEmptyArray (String → Gen String)
damages = NonEmptyArray.cons' pure
  [ lineEdited headOutOfRange
  , lineEdited headOnItself
  , lineEdited headNotNumber
  , lineEdited fieldEmptied
  , swapped
  , appended "\n1\tmore\t_\tNOUN\t_\t_\t0\troot\t_\t_\n"
  , appended "# text = again\n"
  , inserted "1-2\tfused\t_\t_\t_\t_\t_\t_\t_\t_"
  , inserted "1.1\t_\t_\tVERB\t_\t_\t_\t_\t1:conj\t_"
  , inserted "\t\t\t"
  ]

-- | One word row, chosen at random, edited.
lineEdited ∷ (Array String → Gen (Array String)) → String → Gen String
lineEdited edit text = do
  index ← chooseInt 1 (max 1 (Array.length lines - 1))
  fields ← edit (fieldsAt index)
  pure (joinWith "\n" (replacedAt index (joinWith "\t" fields) lines))
  where
  lines = linesOf text
  fieldsAt index = split (Pattern "\t")
    (fromMaybe "" (Array.index lines index))

headOutOfRange ∷ Array String → Gen (Array String)
headOutOfRange fields = pure (replacedAt headField "99" fields)

headOnItself ∷ Array String → Gen (Array String)
headOnItself fields =
  pure (replacedAt headField (fromMaybe "" (Array.head fields)) fields)

headNotNumber ∷ Array String → Gen (Array String)
headNotNumber fields = pure (replacedAt headField "x" fields)

fieldEmptied ∷ Array String → Gen (Array String)
fieldEmptied fields = do
  index ← chooseInt 0 (fieldCount - 1)
  pure (replacedAt index "" fields)

-- | Two word rows, chosen at random, change places.
swapped ∷ String → Gen String
swapped text = do
  first ← chooseInt 1 last
  second ← chooseInt 1 last
  pure (joinWith "\n" (Array.mapWithIndex (swap first second) lines))
  where
  lines = linesOf text
  last = max 1 (Array.length lines - 1)
  swap first second index line
    | index == first = fromMaybe line (Array.index lines second)
    | index == second = fromMaybe line (Array.index lines first)
    | otherwise = line

appended ∷ String → String → Gen String
appended more text = pure (text <> more)

-- | The row placed before a line chosen at random after the first.
inserted ∷ String → String → Gen String
inserted row text = do
  index ← chooseInt 1 (max 1 (Array.length lines))
  pure (joinWith "\n" (fromMaybe lines (Array.insertAt index row lines)))
  where
  lines = linesOf text

linesOf ∷ String → Array String
linesOf text = split (Pattern "\n") text

replacedAt ∷ Int → String → Array String → Array String
replacedAt index value items = fromMaybe items
  (Array.updateAt index value items)
