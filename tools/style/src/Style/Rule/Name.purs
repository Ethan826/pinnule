-- | Rule 9 of readable-functional-code: a name says the word it stands
-- | for. A name is a finding when any of its words (split at capitals,
-- | underscores and digits) is on the denylist below. The rule reports
-- | what binds a name, never what mentions one: declarations, data types
-- | and constructors, argument and pattern variables, record puns, where,
-- | let and do-let bindings, and the labels of rows the module declares.
module Style.Rule.Name (nameFindings) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Foldable (foldMap)
import Data.Maybe (Maybe(..), isJust, maybe)
import Data.String (toLower)
import Data.String.Regex (regex, split)
import Data.String.Regex.Flags (noFlags)
import Data.Tuple (Tuple(..))
import PureScript.CST.Traversal (defaultMonoidalVisitor, foldMapDecl)
import PureScript.CST.Types as CST
import Style.Finding (Finding, tokenFinding)
import Style.Syntax (identText, separatedItems, sitesIn, wheresOf)

-- | A bound name and the token that binds it.
type Bound = { text ∷ String, token ∷ CST.SourceToken }

ruleId ∷ String
ruleId = "abbreviation"

-- | Shortened words: the skill's own examples and the common ones beside
-- | them, grouped by what they shorten.
denylist ∷ Array String
denylist = skillExamples <> valueWords <> codeWords

-- | The examples readable-functional-code gives.
skillExamples ∷ Array String
skillExamples =
  [ "acc", "sofar", "lo", "hi", "expr", "decl", "env", "dir", "pts" ]

-- | Shortened words for values, quantities and positions.
valueWords ∷ Array String
valueWords =
  [ "idx"
  , "tmp"
  , "num"
  , "val"
  , "res"
  , "ret"
  , "len"
  , "cnt"
  , "buf"
  , "src"
  , "dst"
  , "prev"
  , "curr"
  , "elem"
  , "elems"
  , "coord"
  , "coords"
  , "pos"
  , "dims"
  , "seg"
  , "calc"
  ]

-- | Shortened words for parts of programs.
codeWords ∷ Array String
codeWords =
  [ "ctx"
  , "cfg"
  , "msg"
  , "str"
  , "arg"
  , "args"
  , "param"
  , "params"
  , "fn"
  , "func"
  , "obj"
  , "err"
  , "req"
  , "resp"
  , "attr"
  , "attrs"
  , "impl"
  ]

wordBoundary ∷ String
wordBoundary = "(?=[A-Z])|_|[0-9]+"

-- | Findings for one declaration, given every signature in the module.
nameFindings
  ∷ Array (CST.Declaration Void) → CST.Declaration Void → Array Finding
nameFindings declarations declaration = map toFinding
  (Array.filter abbreviated bound)
  where
  bound = declarationNames declarations declaration
    <> foldMapDecl visitor declaration
    <> foldMap siteNames (sitesIn declaration)
  visitor = defaultMonoidalVisitor
    { onBinder = binderNames, onExpr = letNames, onType = labelNames }
  toFinding name = tokenFinding ruleId (messageFor name.text) name.token

messageFor ∷ String → String
messageFor text = "spell out the abbreviation in " <> text

abbreviated ∷ Bound → Boolean
abbreviated name = Array.any onDenylist (wordsOf name.text)

onDenylist ∷ String → Boolean
onDenylist word = Array.elem (toLower word) denylist

wordsOf ∷ String → Array String
wordsOf text = either (const [ text ]) splitText splitter
  where
  splitter = regex wordBoundary noFlags
  splitText pattern = split pattern text

declarationNames
  ∷ Array (CST.Declaration Void) → CST.Declaration Void → Array Bound
declarationNames declarations declaration = case declaration of
  CST.DeclSignature (CST.Labeled labeled) → [ identBound labeled.label ]
  CST.DeclValue fields → unsignedValue declarations fields.name
  CST.DeclData head constructors → dataNames head constructors
  CST.DeclType head _ _ → [ properBound head.name ]
  CST.DeclNewtype head _ name _ → newtypeNames head name
  _ → []

unsignedValue
  ∷ Array (CST.Declaration Void) → CST.Name CST.Ident → Array Bound
unsignedValue declarations name
  | isJust (Array.find (signs name) declarations) = []
  | otherwise = [ identBound name ]

signs ∷ CST.Name CST.Ident → CST.Declaration Void → Boolean
signs name declaration = case declaration of
  CST.DeclSignature (CST.Labeled labeled) → sameName labeled.label name
  _ → false

sameName ∷ CST.Name CST.Ident → CST.Name CST.Ident → Boolean
sameName first second = identText first == identText second

newtypeNames ∷ CST.DataHead Void → CST.Name CST.Proper → Array Bound
newtypeNames head name = [ properBound head.name, properBound name ]

dataNames
  ∷ CST.DataHead Void
  → Maybe (Tuple CST.SourceToken (CST.Separated (CST.DataCtor Void)))
  → Array Bound
dataNames head constructors = Array.cons (properBound head.name)
  (maybe [] constructorNames constructors)
  where
  constructorNames (Tuple _ separated) = map constructorName
    (separatedItems separated)
  constructorName (CST.DataCtor constructor) = properBound constructor.name

binderNames ∷ CST.Binder Void → Array Bound
binderNames binder = case binder of
  CST.BinderVar name → [ identBound name ]
  CST.BinderNamed name _ _ → [ identBound name ]
  CST.BinderRecord (CST.Wrapped wrapped) → maybe [] punNames wrapped.value
  _ → []
  where
  punNames separated = Array.mapMaybe punName (separatedItems separated)

punName ∷ ∀ item. CST.RecordLabeled item → Maybe Bound
punName labeled = case labeled of
  CST.RecordPun name → Just (identBound name)
  _ → Nothing

letNames ∷ CST.Expr Void → Array Bound
letNames expression = case expression of
  CST.ExprLet letIn → foldMap bindingName letIn.bindings
  CST.ExprDo block → foldMap statementNames block.statements
  CST.ExprAdo block → foldMap statementNames block.statements
  _ → []

statementNames ∷ CST.DoStatement Void → Array Bound
statementNames statement = case statement of
  CST.DoLet _ bindings → foldMap bindingName bindings
  _ → []

siteNames ∷ { guarded ∷ CST.Guarded Void, arm ∷ Boolean } → Array Bound
siteNames site = foldMap whereNames (wheresOf site.guarded)

whereNames ∷ CST.Where Void → Array Bound
whereNames (CST.Where found) = maybe [] fromBindings found.bindings
  where
  fromBindings (Tuple _ bindings) = foldMap bindingName
    (NonEmptyArray.toArray bindings)

bindingName ∷ CST.LetBinding Void → Array Bound
bindingName binding = case binding of
  CST.LetBindingName fields → [ identBound fields.name ]
  _ → []

labelNames ∷ CST.Type Void → Array Bound
labelNames signature = case signature of
  CST.TypeRecord (CST.Wrapped wrapped) → rowLabels wrapped.value
  CST.TypeRow (CST.Wrapped wrapped) → rowLabels wrapped.value
  _ → []

rowLabels ∷ CST.Row Void → Array Bound
rowLabels (CST.Row row) = maybe [] labelsOf row.labels
  where
  labelsOf separated = map labelBound (separatedItems separated)
  labelBound (CST.Labeled labeled) = labelOf labeled.label

labelOf ∷ CST.Name CST.Label → Bound
labelOf (CST.Name { name: CST.Label text, token }) = { text, token }

identBound ∷ CST.Name CST.Ident → Bound
identBound (CST.Name { name: CST.Ident text, token }) = { text, token }

properBound ∷ CST.Name CST.Proper → Bound
properBound (CST.Name { name: CST.Proper text, token }) = { text, token }
