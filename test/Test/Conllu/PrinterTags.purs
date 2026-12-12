-- | The tags `Test.Conllu.Printer` gives each word as UD v2 writes them
-- | (P2-T06b ruling 4): a head's part of speech, a modifier's relation,
-- | and whether a modifier stands before its word. Moved from the printer
-- | unchanged, but for the relative heads and clauses P3-T02b adds, which
-- | the round trip never generates (the bridge refuses them, ruling 6).
module Test.Conllu.PrinterTags
  ( uposOf
  , relationOf
  , isPremodifier
  , verbRelationOf
  , isVerbPremodifier
  ) where

import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (NounModifier(..))
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier

uposOf ∷ Head → String
uposOf head = case head of
  Noun _ → "NOUN"
  Pronoun _ → "PRON"
  Name _ → "PROPN"
  Relative _ → "PRON"
  Understood understood → uposOf understood

relationOf ∷ NounModifier → String
relationOf modifier = case modifier of
  Article _ → "det"
  Adjective _ → "amod"
  AttributiveNoun _ → "compound"
  Prepositional _ → "nmod"
  Coordinate coordinated → relationOf coordinated.first
  Possessive _ → "nmod:poss"
  RelativeClause _ → "acl:relcl"
  RelativePossessive _ → "nmod:poss"

isPremodifier ∷ NounModifier → Boolean
isPremodifier modifier = case modifier of
  Prepositional _ → false
  Coordinate coordinated → isPremodifier coordinated.first
  _ → true

verbRelationOf ∷ VerbModifier → String
verbRelationOf modifier = case modifier of
  VerbModifier.Adverb _ → "advmod"
  VerbModifier.Prepositional _ → "obl"
  VerbModifier.Coordinate coordinated → verbRelationOf coordinated.first
  VerbModifier.RelativeAdverb _ → "advmod"

isVerbPremodifier ∷ VerbModifier → Boolean
isVerbPremodifier modifier = case modifier of
  VerbModifier.Adverb _ → true
  VerbModifier.Prepositional _ → false
  VerbModifier.Coordinate coordinated → isVerbPremodifier coordinated.first
  VerbModifier.RelativeAdverb _ → true
