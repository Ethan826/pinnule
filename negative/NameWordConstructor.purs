-- | The name word constructor is hidden, so only `mkNameWord` can build
-- | one, and a name built by hand holds no thin space (P2-T05 review F4).
-- expect: Unknown data constructor Word.NameWord
module Negative.NameWordConstructor where

import Domain.Grammar.Word as Word

forged ∷ Word.NameWord
forged = Word.NameWord "Bird\x2009Song"
