-- | An exhaustive scorer for G4e's trade (`Features.Layout.CoordinationTrade`)
-- | on real joined groups, apart from the layout's own scan. For each
-- | phrase before the last, with every other conjunct forced to the step
-- | the layout chose for it (`Test.CoordinatedContext`), the phrase is
-- | hung afresh at its own step, at the bound, and from every step
-- | between, nothing reused and nothing pruned, and the gap after each
-- | hanging is measured in the drawing the layout makes with it.
-- |
-- | From those it finds the depth scan's choice by its rule: the phrase
-- | at its own step if its gap is the least there, otherwise at the first
-- | step requested whose gap is the least, otherwise the earliest no wider
-- | than the bound's, otherwise at the bound. The least gap is the one the
-- | phrase is drawn with hung far below everything, and the bound a band
-- | below the lowest point of the conjuncts to its right. Then it scores
-- | that hanging and the phrase hung from each step from its own to the
-- | one the settled hanging takes, the last left out, by the fall of the
-- | junction each takes plus its gap, and keeps the first of the least,
-- | the settled hanging ahead of them all. The layout must draw the
-- | phrase at the step and gap that one has.
module Test.TradeGroups (tradeFaults) where

import Prelude

import Data.Array as Array
import Data.Either (Either, note)
import Data.Foldable (foldl, maximum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Data.Unfoldable (unfoldr)
import Domain.Diagram (Branch(..), CoordinationBranch)
import Domain.Geometry (Units, fromInt, times)
import Domain.Slope (modifierDimensions)
import Features.Layout.CoordinationRow (bandBelow, bottomOf)
import Features.Layout.Lowering (Lowering(..), afresh)
import Features.Layout.Style (Style)
import Test.CoordinatedContext
  ( Context
  , chosenAt
  , contextOf
  , drawnWith
  , gapsOf
  , hangingOf
  , hungAt
  , replacing
  )

-- | The step the phrase's junction takes, the gap after it as drawn, and
-- | the step it was requested from, if one was.
type Hung = { step ∷ Units, gap ∷ Units, request ∷ Maybe Units }

-- | What the scorer measures of one phrase: how it hangs at its own step
-- | and at the bound, from each step between, and the least gap.
type Found =
  { own ∷ Hung, deepest ∷ Hung, requests ∷ Array Hung, least ∷ Units }

-- | How many bands below the bound the least gap is measured.
farBands ∷ Int
farBands = 8

-- | A fault for each phrase before the last that the layout draws at
-- | another step or gap than the scorer chooses.
tradeFaults ∷ Style → CoordinationBranch → Either String (Array String)
tradeFaults style coordination = do
  context ← contextOf style (hangingOf coordination) coordination
  Array.catMaybes <$> traverse (faultAt context) (phrasesBeforeLast context)

-- | The fault at the phrase, if the layout draws it otherwise.
faultAt ∷ Context → Int → Either String (Maybe String)
faultAt context index = do
  found ← foundAt context index
  drawnGap ← note "no gap" (Array.index context.laid.gaps index)
  chosen ← traded context index found (settledOf found)
  let
    laid = { step: chosenAt context index, gap: drawnGap }
    expected = { step: Just chosen.step, gap: chosen.gap }
  pure (if laid == expected then Nothing else Just (named laid expected))
  where
  named laid expected = "conjunct " <> show index <> " drawn at "
    <> show laid
    <> ", scored least at "
    <> show expected

-- | The phrase hung at its own step, at the bound, far below, and from
-- | each step between the first two, each measured.
foundAt ∷ Context → Int → Either String Found
foundAt context index = do
  own ← weighed context index Nothing Nothing
  let bound = boundAt context index
  deepest ← weighed context index (Just (Beneath bound)) Nothing
  far ← weighed context index (Just (Beneath (farBelow context bound)))
    Nothing
  requests ← traverse (requestedAt context index)
    (stepsBetween (own.step <> fromInt 1) deepest.step)
  pure { own, deepest, requests, least: far.gap }

-- | The phrase hung from the step given.
requestedAt ∷ Context → Int → Units → Either String Hung
requestedAt context index step =
  weighed context index (Just (FromStep step)) (Just step)

-- | The phrase hung as asked, the step its junction takes and the gap
-- | after it in the drawing the layout makes with it.
weighed
  ∷ Context → Int → Maybe Lowering → Maybe Units → Either String Hung
weighed context index lowering request = do
  fragment ← hungAt context index lowering
  step ← note "no junction" (Array.head fragment.junctions)
  drawn ← drawnWith context (afresh (replacing context index fragment))
  gap ← note "no gap" (Array.index (gapsOf drawn) index)
  pure { step, gap, request }

-- | A band below the lowest point of the conjuncts right of the phrase,
-- | each at the step the layout chose for it.
boundAt ∷ Context → Int → Units
boundAt context index = bandBelow context.style
  (fromMaybe mempty (maximum (map bottomOf right)))
  where
  right = Array.drop (index + 1) context.forced

-- | So many bands below the bound.
farBelow ∷ Context → Units → Units
farBelow context bound = bound
  <> times farBands (bandBelow context.style mempty)

-- | The depth scan's choice: at its own step if its gap is the least; the
-- | first request whose gap is; the earliest, its own step first, no
-- | wider than the bound's; or the bound's.
settledOf ∷ Found → Hung
settledOf found
  | found.own.gap <= found.least = found.own
  | otherwise =
      fromMaybe earliestOrBound
        (Array.find atLeast found.requests)
      where
      atLeast hung = hung.gap <= found.least
      noWider hung = hung.gap <= found.deepest.gap
      earliestOrBound = fromMaybe found.deepest
        (Array.find noWider (Array.cons found.own found.requests))

-- | The first of least score among the settled hanging and the phrase
-- | hung from each step from its own to the settled one's, the last left
-- | out: its own step's hanging and the settled one where they were made,
-- | and a step past the bound's hung now.
traded ∷ Context → Int → Found → Hung → Either String Hung
traded context index found settled = foldl lesser settled <$> traverse
  candidateAt
  (stepsBetween found.own.step settled.step)
  where
  candidateAt step
    | step == found.own.step = pure found.own
    | Just step == settled.request = pure settled
    | otherwise = requested step
  requested step = maybe (requestedAt context index step) pure
    (Array.find (requestFor step) found.requests)
  requestFor step hung = hung.request == Just step
  lesser best next
    | scoreOf next < scoreOf best = next
    | otherwise = best

-- | The fall of the junction the phrase takes, and the gap after it.
scoreOf ∷ Hung → Units
scoreOf hung = times modifierDimensions.fall hung.step <> hung.gap

-- | Every step from the first to the last, the last left out.
stepsBetween ∷ Units → Units → Array Units
stepsBetween first last = unfoldr next first
  where
  next step
    | step >= last = Nothing
    | otherwise = Just (withNext step)
  withNext step = Tuple step (step <> fromInt 1)

-- | The index of each phrase among the conjuncts but the last.
phrasesBeforeLast ∷ Context → Array Int
phrasesBeforeLast context = Array.catMaybes
  (Array.mapWithIndex phraseIndex (Array.dropEnd 1 context.conjuncts))
  where
  phraseIndex index branch = case branch of
    Phrase _ → Just index
    _ → Nothing
