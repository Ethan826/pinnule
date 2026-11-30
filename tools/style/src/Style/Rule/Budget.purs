-- | Rule 6 of readable-functional-code: each top-level declaration stays
-- | within 30 lines, 8 where bindings, 8 branches and a nesting depth of
-- | 3. A branch counts only when its body does something: arms whose
-- | bodies are bare names or literals form a lookup table. Depth counts
-- | nested case and if expressions, guards and where blocks.
module Style.Rule.Budget (budgetFindings) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldMap, maximum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Tuple (Tuple(..))
import PureScript.CST.Range (rangeOf)
import PureScript.CST.Traversal (defaultMonoidalVisitor, foldMapDecl)
import PureScript.CST.Types as CST
import Style.Finding (Finding, findingAt)
import Style.Syntax (Site, atomic, branchBodies, sitesIn, wheresOf)

-- | The budgets, from readable-functional-code's table.
budgets ∷ { lines ∷ Int, bindings ∷ Int, branches ∷ Int, depth ∷ Int }
budgets = { lines: 30, bindings: 8, branches: 8, depth: 3 }

-- | Findings for one declaration.
budgetFindings ∷ CST.Declaration Void → Array Finding
budgetFindings declaration = Array.concat
  [ over "budget-lines" "lines" budgets.lines lineCount
  , over "budget-where" "where bindings" budgets.bindings bindingCount
  , over "budget-branches" "branches" budgets.branches branchCount
  , over "budget-depth" "nested decisions" budgets.depth depth
  ]
  where
  range = rangeOf declaration
  lineCount = range.end.line - range.start.line + 1
  sites = sitesIn declaration
  bindingCount = Array.length (foldMap siteBindings sites)
  branchCount = Array.length
    (Array.filter doesSomething (branchBodies declaration))
  depth = deepest (decisionRanges declaration sites)
  over rule measure limit count = overBudget rule measure limit count range

overBudget ∷ String → String → Int → Int → CST.SourceRange → Array Finding
overBudget rule measure limit count range
  | count > limit = [ budgetFinding rule measure limit range ]
  | otherwise = []

budgetFinding ∷ String → String → Int → CST.SourceRange → Finding
budgetFinding rule measure limit range =
  findingAt rule (budgetMessage measure limit) range

budgetMessage ∷ String → Int → String
budgetMessage measure limit = "split this declaration: more than "
  <> show limit
  <> " "
  <> measure

doesSomething ∷ CST.Expr Void → Boolean
doesSomething body = not (atomic body)

-- | The names bound in a site's where blocks, one per function however
-- | many clauses it has.
siteBindings ∷ Site → Array String
siteBindings site = foldMap whereBindings (wheresOf site.guarded)

whereBindings ∷ CST.Where Void → Array String
whereBindings (CST.Where found) = maybe [] namesIn found.bindings
  where
  namesIn (Tuple _ bindings) = Array.nub
    (Array.mapMaybe bindingName (NonEmptyArray.toArray bindings))

bindingName ∷ CST.LetBinding Void → Maybe String
bindingName binding = case binding of
  CST.LetBindingName fields → Just (identOf fields.name)
  CST.LetBindingPattern _ token _ → Just (show token.range.start.line)
  _ → Nothing

identOf ∷ CST.Name CST.Ident → String
identOf (CST.Name { name: CST.Ident text }) = text

-- | Where each decision in a declaration sits: its case and if
-- | expressions, its guards and its where blocks.
decisionRanges ∷ CST.Declaration Void → Array Site → Array CST.SourceRange
decisionRanges declaration sites = foldMapDecl visitor declaration
  <> foldMap siteDecisions sites
  where
  visitor = defaultMonoidalVisitor { onExpr = expressionDecision }

expressionDecision ∷ CST.Expr Void → Array CST.SourceRange
expressionDecision expression = case expression of
  CST.ExprCase _ → [ rangeOf expression ]
  CST.ExprIf _ → [ rangeOf expression ]
  _ → []

siteDecisions ∷ Site → Array CST.SourceRange
siteDecisions site = guardRange site.guarded
  <> Array.mapMaybe whereRange (wheresOf site.guarded)

guardRange ∷ CST.Guarded Void → Array CST.SourceRange
guardRange guarded = case guarded of
  CST.Guarded _ → [ rangeOf guarded ]
  _ → []

whereRange ∷ CST.Where Void → Maybe CST.SourceRange
whereRange (CST.Where found) = map rangeOfBindings found.bindings

rangeOfBindings
  ∷ Tuple CST.SourceToken (NonEmptyArray.NonEmptyArray (CST.LetBinding Void))
  → CST.SourceRange
rangeOfBindings (Tuple keyword bindings) =
  { start: keyword.range.start, end: last.end }
  where
  last = rangeOf (NonEmptyArray.last bindings)

-- | The most decisions any one decision sits inside, itself included.
deepest ∷ Array CST.SourceRange → Int
deepest ranges = fromMaybe 0 (maximum (map enclosing ranges))
  where
  enclosing inner = Array.length (Array.filter (encloses inner) ranges)

encloses ∷ CST.SourceRange → CST.SourceRange → Boolean
encloses inner outer = notAfter outer.start inner.start
  && notAfter inner.end outer.end

notAfter ∷ CST.SourcePos → CST.SourcePos → Boolean
notAfter first second = first.line < second.line
  || first.line == second.line && first.column <= second.column
