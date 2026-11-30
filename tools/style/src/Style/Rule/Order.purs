-- | Rule 8 of readable-functional-code: a module runs types with their
-- | instances, then constants, then exported functions, then private
-- | ones. It may move forward through those sections and never back. A
-- | signature and the clauses of its value count as one item.
module Style.Rule.Order (orderFindings) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import PureScript.CST.Range (rangeOf)
import PureScript.CST.Types as CST
import Style.Finding (Finding, findingAt)
import Style.Syntax (constantNames, delimitedItems, identText)

-- | The sections of a module, in the order they must appear.
data Section = Types | Constants | ExportedFunctions | PrivateFunctions

derive instance eqSection ∷ Eq Section
derive instance ordSection ∷ Ord Section

-- | One item of a module: its value name, if any, its section and where it
-- | starts.
type Item =
  { name ∷ Maybe String, section ∷ Section, range ∷ CST.SourceRange }

-- | Whether a value is exported, from the export list.
type Exported = String → Boolean

-- | The furthest section reached so far and the findings made.
type Walk = { furthest ∷ Section, findings ∷ Array Finding }

ruleId ∷ String
ruleId = "module-order"

message ∷ String
message = "order the module as types, constants, exported functions, "
  <> "then private functions"

-- | Findings for a whole module.
orderFindings ∷ CST.Module Void → Array Finding
orderFindings (CST.Module parts) = walked.findings
  where
  CST.ModuleHeader header = parts.header
  CST.ModuleBody body = parts.body
  exported = maybe everything exportedNames header.exports
  constants = constantNames body.decls
  sectionOf = valueSection constants exported
  items = itemsOf (Array.mapMaybe (itemOf sectionOf) body.decls)
  walked = Array.foldl step { furthest: Types, findings: [] } items

everything ∷ Exported
everything _ = true

exportedNames ∷ CST.DelimitedNonEmpty (CST.Export Void) → Exported
exportedNames exports name = Array.elem name
  (Array.mapMaybe valueExport (delimitedItems exports))

valueExport ∷ CST.Export Void → Maybe String
valueExport export = case export of
  CST.ExportValue name → Just (identText name)
  _ → Nothing

valueSection ∷ Array String → Exported → String → Section
valueSection constants exported name
  | Array.elem name constants = Constants
  | exported name = ExportedFunctions
  | otherwise = PrivateFunctions

itemOf ∷ (String → Section) → CST.Declaration Void → Maybe Item
itemOf sectionOf declaration = case declaration of
  CST.DeclSignature (CST.Labeled labeled) →
    valueItem sectionOf labeled.label declaration
  CST.DeclValue fields → valueItem sectionOf fields.name declaration
  CST.DeclFixity _ → Nothing
  CST.DeclForeign _ _ _ → Nothing
  CST.DeclError _ → Nothing
  _ → Just (typeItem declaration)

valueItem
  ∷ (String → Section)
  → CST.Name CST.Ident
  → CST.Declaration Void
  → Maybe Item
valueItem sectionOf name declaration = Just
  { name: Just text, section: sectionOf text, range: rangeOf declaration }
  where
  text = identText name

typeItem ∷ CST.Declaration Void → Item
typeItem declaration =
  { name: Nothing, section: Types, range: rangeOf declaration }

-- | Drop each item that continues the one before it: a value after its
-- | signature, or a further clause of the same function.
itemsOf ∷ Array Item → Array Item
itemsOf items = Array.catMaybes (Array.zipWith keepNew previous items)
  where
  previous = Array.cons Nothing (map Just items)

keepNew ∷ Maybe Item → Item → Maybe Item
keepNew before item
  | continues before item = Nothing
  | otherwise = Just item

continues ∷ Maybe Item → Item → Boolean
continues before item = maybe false (sameValue item) before

sameValue ∷ Item → Item → Boolean
sameValue item before = maybe false (equalsName before) item.name

equalsName ∷ Item → String → Boolean
equalsName before name = before.name == Just name

step ∷ Walk → Item → Walk
step walk item =
  if item.section < walk.furthest then reported walk item
  else walk { furthest = item.section }

reported ∷ Walk → Item → Walk
reported walk item = walk { findings = Array.snoc walk.findings finding }
  where
  finding = findingAt ruleId message item.range
