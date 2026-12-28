# Gallery

One drawing per construct Pinnule draws today, each from the analysis
beside it, exactly as `pinnule render` writes it in EB Garamond with the
reference style. An analysis with one alternative is drawn as
`<name>.svg`; one with several as `<name>/1.svg`, `<name>/2.svg` and so
on, as `pinnule render <name>.json --out-dir <name>` writes them. Each
drawing has a copy on a paper panel, `<name>-panel.svg`, which this page
shows so that the dark ink reads in dark mode too; Pinnule's own drawings
stay transparent. A test, `scripts/gallery.test.mjs`, renders every
analysis again and fails if any file here differs. The
[grammar primer](../grammar-primer.md) explains the terms.

On each clause and conjunct line, Pinnule centers the words and their
modifier attachments between dividers or endpoints. It places the
dividers to give the shortest line that satisfies the clearances in
the print geometry rules (G2d). The words of a simple apposition are
centered together, and its modifiers retain their places under their
own words. Words beside a leaning complement divider clear its stroke
by half a tall letter. Where a fork opens, its conjunct lines start at
the dashed line and the conjunctions read upward. Where the fork closes,
the line ends are flush. A fork that only closes has its dashed line
at the right ends, with conjunctions reading downward. Light arms meet
halfway down the fork and turn steeper above 7.4 tall letters. In a fork
of three lines the middle line is level with the apex.

A closing fork with a correlative, such as *Both ... and*, follows
*Higher Lessons* p. 39. Its dashed line stands inside the ends of the
lines. A fork that opens is still drawn in an older way if it has a
correlative, or if a relative clause hangs under one of its lines: its
arms are heavy and always at one angle, and its dashed line stands
inside them.

## Noun as subject

"Love conquers." A noun, *Love*, is the subject; the verb is one word, and
nothing modifies either. Analysis: [noun-subject.json](noun-subject.json).

![Love and conquers on one baseline, divided by a vertical line that crosses it](noun-subject-panel.svg)

## Pronoun as subject

"She sings." A pronoun, *She*, is the subject, drawn where a noun would
be. Analysis: [pronoun-subject.json](pronoun-subject.json).

![She and sings on one baseline, divided by a vertical line](pronoun-subject-panel.svg)

## Verb of several words

"Birds are singing." The verb's two words, *are singing*, are written
together after the divider. Analysis: [verb-phrase.json](verb-phrase.json).

![Birds, then are singing as one label after the divider](verb-phrase-panel.svg)

## Article

"The bell rang." The article *The* hangs on a slant under *bell*.
Analysis: [article.json](article.json).

![bell and rang on the baseline, The on a slant under bell](article-panel.svg)

## Adjective

"Tall trees sway." The adjective *Tall* hangs on a slant under *trees*.
Analysis: [adjective.json](adjective.json).

![trees and sway on the baseline, Tall on a slant under trees](adjective-panel.svg)

## Attributive noun

"The cold November rain is falling." The noun *November* describes *rain*
and hangs under it beside the article and the adjective; the verb has two
words. Analysis: [attributive-noun.json](attributive-noun.json).

![rain and is falling on the baseline, The, cold and November on slants under rain](attributive-noun-panel.svg)

## Adverb

"The leaves fall quietly." The adverb *quietly* hangs on a slant under
the verb *fall*. Analysis: [adverb.json](adverb.json).

![leaves and fall on the baseline, The under leaves, quietly under fall](adverb-panel.svg)

## Adverb of an adjective

"A highly enjoyable entertainment was provided." (Reed and Kellogg,
*Higher Lessons in English*, Lesson 14, sentence 8; corpus C02.) The
adverb *highly* modifies the adjective *enjoyable*: it hangs on a slant
parallel to *enjoyable*'s, on its lower left, from a short leg that leaves
*enjoyable*'s slant partway down and runs left. Analysis:
[adverb-of-adjective.json](adverb-of-adjective.json).

![entertainment and was provided on the baseline, A and enjoyable on slants under entertainment, highly on a parallel slant joined to enjoyable's by a short leg to the left](adverb-of-adjective-panel.svg)

## Adverb of an adverb

"The leaves fall very quietly." (*Higher Lessons*, Lesson 14, sentence 1;
corpus C01.) The adverb *very* modifies the adverb *quietly* and hangs
from its slant the same way. Analysis:
[adverb-of-adverb.json](adverb-of-adverb.json).

![leaves and fall on the baseline, The under leaves, quietly under fall, very on a parallel slant joined to quietly's by a short leg to the left](adverb-of-adverb-panel.svg)

## Prepositional phrase on a noun

"The first astronomical observatory in Europe was erected at Seville by
the Saracens." (*Higher Lessons*, Lesson 17, sentence 12; corpus C09.) The
phrase *in Europe* describes the noun *observatory*: the preposition *in*
is written on a slant under it, like any modifier's word, and the object
*Europe* stands centered on a horizontal line leaving the slant to the
right. The slant continues a short distance below the horizontal.
*at Seville* and *by the Saracens* hang under the verb the same way.
Analysis: [phrase-on-noun.json](phrase-on-noun.json).

![observatory and was erected on the baseline; The, first, astronomical and the slant of in under observatory, Europe on in's horizontal; at and by on slants under was erected, Seville and Saracens on their horizontals](phrase-on-noun-panel.svg)

## Prepositional phrase on a verb

"The breezy morning died into silent noon." (*Higher Lessons*, Lesson 17,
sentence 5; corpus C06.) The phrase *into silent noon* says where the
morning died: *into* hangs under the verb *died*, and *noon* stands on the
phrase's horizontal with its own adjective, *silent*, hanging under it.
Analysis: [phrase-on-verb.json](phrase-on-verb.json).

![morning and died on the baseline; The and breezy under morning; into on a slant under died, noon on its horizontal, silent under noon](phrase-on-verb-panel.svg)

## Phrase inside a phrase

"The pitch of the musical note depends upon the rapidity of vibration."
(*Higher Lessons*, Lesson 17, sentence 1; corpus C05.) *of vibration*
describes *rapidity*, the object of *upon*, so it hangs from *rapidity*'s
horizontal as *upon* hangs from the verb's line: phrases nest. Analysis:
[nested-phrase.json](nested-phrase.json).

![pitch and depends on the baseline; of under pitch with note on its horizontal; upon under depends with rapidity on its horizontal, and of under rapidity with vibration on a lower horizontal](nested-phrase-panel.svg)

## Adverb of a whole phrase

"Genius can breathe freely only in the atmosphere of freedom."
(*Higher Lessons*, Lesson 17, sentence 8; corpus C07.) *only* modifies
the whole phrase *in the atmosphere of freedom*. Two strokes from *in*'s
slant and the object's horizontal meet below the corner, where *only*'s
slant begins. The preposition has its tail, and the object's word and
modifiers are centered. Analysis:
[adverb-of-phrase.json](adverb-of-phrase.json).

![Genius and can breathe on the baseline; freely and in under the verb; atmosphere centered on its horizontal, with the and of freedom under it; only hanging from two strokes meeting below the corner](adverb-of-phrase-panel.svg)

## Adverb of a preposition

"The Suspension Bridge is stretched across the Niagara river just below
the Falls." (*Higher Lessons*, Lesson 17, sentence 9; corpus C08.)
*just* modifies the preposition *below* alone, so it hangs from *below*'s
slant as an adverb of an adverb hangs from its principal: a parallel
slant joined by a short leg to the left. *Suspension* and *Niagara* are
attributive nouns here. Analysis:
[adverb-of-preposition.json](adverb-of-preposition.json).

![Bridge and is stretched on the baseline; across and below under the verb, river and Falls on their horizontals; just on a parallel slant joined to below's slant by a short leg to the left](adverb-of-preposition-panel.svg)

## Direct object

"Dogs chase cats." The direct object *cats* follows a short divider that
stands on the baseline without crossing it. Analysis:
[direct-object.json](direct-object.json).

![Dogs, chase and cats on one baseline, cats behind a short divider](direct-object-panel.svg)

## Direct object with a modifier

"Clear thinking makes clear writing." Each adjective hangs under the noun
it describes, one under the subject and one under the object. Analysis:
[object-modifiers.json](object-modifiers.json).

![thinking, makes and writing on the baseline, Clear under thinking and clear under writing](object-modifiers-panel.svg)

## Compound subject

"All forms of the lever and all the principal kinds of hinges are found in
the body." (*Key to Higher Lessons*, 20.7; corpus C16.) The subject has
two parts, *forms* and *kinds*, joined by *and*. Each stands on its own
line with its own modifiers and phrase hanging below it; the lines are
stacked one above the other and join the baseline in a fork that closes
into the divider. The conjunction is written down the dashed line between
them. Analysis: [compound-subject.json](compound-subject.json).

![forms above kinds, each on its own line with All and of the lever under forms, all, the, principal and of hinges under kinds; the two lines close into the baseline before the divider, and written down a dashed line between them; are found and in the body after the divider](compound-subject-panel.svg)

## Compound predicate

"James studies grammar and recites poems." (The design's worked example;
corpus S04.) The predicate has two parts, each a verb with its own
object: *studies grammar* and *recites poems*. The fork opens after the
divider, and each part's line holds its verb, its object divider and its
object. Analysis: [compound-predicate.json](compound-predicate.json).

![James on the baseline, then a fork opening after the divider into two lines, studies and grammar on the upper, recites and poems on the lower, each object behind its own short divider, and between the lines on a dashed line](compound-predicate-panel.svg)

## Shared object

"James and John study and recite grammar and arithmetic." (*Higher
Lessons*, 28.15; corpus C17.) Both verbs take the same objects, so the
predicate's fork opens after the divider and closes again, and the
compound object stands after the closing point, behind the object
divider, on a fork of its own. Analysis:
[shared-object.json](shared-object.json).

![James and John close into the baseline, with and reading downward. Study and recite open at the subject divider and close before the object divider. Grammar and arithmetic open after that divider. Both opening forks write and upward.](shared-object-panel.svg)

## Compound object

"Every stalk, bud, flower, and seed displays a figure, a proportion, a
harmony, beyond the reach of art." (*Higher Lessons*, 28.12, with the
*Key*'s reading; corpus C19.) The direct object has three parts, joined
by conjunctions the sentence leaves out, each written *x*. All three
lines start at the dashed line. The first and last have arms.
The phrase *beyond the reach of art*, which all three share, hangs from
the stretch between the object divider and the point where the fork
opens, as *Every* hangs between the subject's fork and the divider. The
subject's two understood conjunctions are written *x*.
Analysis: [compound-object.json](compound-object.json).

![Stalk, bud, flower and seed close into the baseline, with x, x and and beside the dash and Every under the merged stretch. After displays, figure, proportion and harmony open with a under each word, x in both gaps and beyond the reach of art under the shared stretch.](compound-object-panel.svg)

## Compound object of a preposition

"Cotton grows in Egypt, India, and the United States." (A phrase from
*Graded Lessons*, Lesson 46; corpus S02.) The phrase's object has three
parts, the last the name *United States*, one label like any name. The
fork opens from the phrase's horizontal, a short stretch after
the junction where the horizontal leaves the slant, and stands wholly
below the line the phrase hangs from. Analysis:
[compound-phrase-object.json](compound-phrase-object.json).

![Cotton and grows stand on the baseline. In slants under grows and opens into Egypt, India and the United States. The labels x and and read upward beside the dashed line.](compound-phrase-object-panel.svg)

## Shared modifier

"On Sundays the villagers rested and prayed." (Corpus S03.) *On
Sundays* tells when both actions happened, so it hangs from the stretch
of line that stands for the whole predicate, between the divider and the
point where the fork opens, not from either verb. Analysis:
[shared-modifier.json](shared-modifier.json).

![villagers with the under it on the baseline; after the divider, On on a slant with Sundays on its horizontal, hanging before the fork that opens into rested above prayed](shared-modifier-panel.svg)

## Understood conjunction

"Anxious wives, sisters, and mothers wait for the news." (*Higher
Lessons*, 20.1, without its interjection; corpus S01.) The sentence
writes no conjunction between *wives* and *sisters*; the analysis names
the one understood, and the drawing marks it with *x*. *Anxious*
describes all three, so it hangs between the subject's fork and the
divider. Analysis: [understood-joiner.json](understood-joiner.json).

![wives, sisters and mothers stacked and closing into the baseline, x and and written down the dashed line, Anxious under the stretch before the divider; wait, with for the news under it](understood-joiner-panel.svg)

## Correlative

"Both friend and foe applauded." (*Higher Lessons*, 20.16; corpus C11.)
*Both* pairs with *and*: it is written down the page beside *and*, on
the side toward the point where the fork closes, and joined to it by a
short dashed line. Analysis: [correlative.json](correlative.json).

![friend above foe closing into the baseline before the divider, then applauded; and written down the dashed line between them, Both beside it joined by a short dashed line](correlative-panel.svg)

## Coordinated adjectives

"The mental, moral, and muscular powers are improved by use." (*Higher
Lessons*, 20.3; corpus C12.) Three adjectives describe *powers* together.
Each hangs on its own slant, side by side. One dashed line crosses from
the first slant to the last, about one and a half tall letters below the
line, and each gap's conjunction stands on it: *x* where the sentence
leaves it out, as the *Key* writes it. The last word starts where it
would if it hung alone; the others start below the dashed line. A last
word with a modifier of its own, as in "young and very old", starts
below the dashed line too; a modifier of a whole phrase does not count.
*The* is not part of the coordination, so it hangs outside it. Analysis:
[coordinated-adjectives.json](coordinated-adjectives.json).

![powers and are improved on the baseline; The on a slant under powers, then mental, moral and muscular on three slants side by side, a dashed line crossing them with x and and standing on it between the slants; by use under the verb](coordinated-adjectives-panel.svg)

## Coordinated adverbs

"Some men sin deliberately and presumptuously." (*Higher Lessons*,
20.13; corpus C13.) Two adverbs joined by *and* modify the verb; they
hang side by side under *sin*, joined by the dashed line. Analysis:
[coordinated-adverbs.json](coordinated-adverbs.json).

![men and sin on the baseline, Some under men; deliberately and presumptuously on two slants side by side under sin, a dashed line crossing them with and standing on it](coordinated-adverbs-panel.svg)

## Coordinated phrases

"The hero of the Book of Job came from a strange land and of a strange
parentage." (*Higher Lessons*, 20.4; corpus C14.) Two phrases joined by
*and* modify *came*. Their slants stand side by side, joined by the
dashed line; the first phrase's object, *land*, hangs lower than the
second's, below the foot of *of*'s slant, as Reed and Kellogg draw it.
Analysis: [coordinated-phrases.json](coordinated-phrases.json).

![hero and came on the baseline; The and of the Book of Job under hero; from and of on slants side by side under came, a dashed line crossing them with and standing on it; parentage on of's horizontal, and land on from's horizontal below it](coordinated-phrases-panel.svg)

## Name

"The old, historic Charter Oak was blown down." (*Higher Lessons*, 14.2;
corpus C26.) *Charter Oak* is a name of two words, the subject's head,
written as one label where a one-word noun would stand. Analysis:
[name.json](name.json).

![Charter Oak and was blown on the baseline; The, old and historic on slants under Charter Oak, down under was blown](name-panel.svg)

## Possessive

"Elizabeth's favorite sailed." The possessive *Elizabeth's* tells whose
favorite, and hangs on a slant under *favorite*, as an adjective would.
Analysis: [possessive.json](possessive.json).

![favorite and sailed on the baseline, Elizabeth's on a slant under favorite](possessive-panel.svg)

## Possessive of a possessive

"John lay on his Master's breast." *Master's* describes *breast*, and
*his* describes *Master's*: it hangs on a slant parallel to *Master's*,
joined to it by a short leg, as *Key* p. 57 draws it. Analysis:
[nested-possessive.json](nested-possessive.json).

![John and lay on the baseline; on hangs from lay with breast on its horizontal; Master's on a slant under breast, his on a slant joined to Master's by a short leg](nested-possessive-panel.svg)

## Appositive

"John, the beloved disciple, lay on his Master's breast." (*Higher
Lessons*, 33.14; corpus C22.) The appositive *disciple* is written after
*John* on the same line, in parentheses: "( disciple" is one label and
")" another, set a word space after the words, or further on when the
appositive's modifiers reach past them. *The* and *beloved* hang under
*disciple*, between the parentheses. Analysis:
[appositive.json](appositive.json).

![John, then ( disciple ) on the same baseline before lay; the and beloved on slants under disciple; on hangs from lay with breast on its horizontal, Master's under breast and his joined to Master's by a short leg](appositive-panel.svg)

## Compound appositive

"The lamp of a man's life has three wicks—brain, blood, and breath."
(*Higher Lessons*, 33.10; corpus C23.) *Brain, blood, and breath* name
the wicks again: a compound appositive, drawn as a fork after *wicks*
inside large parentheses, as the *Key* (p. 56) draws it. The object's
line runs from *wicks* through "(" to the fork's point and ends there;
the conjunct lines start at the dashed line and open to the right.
Beside the dash, "x" marks the conjunction the sentence leaves out.
The written "and" reads upward. ")" stands past the lines' right ends.
The parentheses are curves the
height of the fork, drawn in the light stroke of a modifier's slant.
Analysis: [compound-appositive.json](compound-appositive.json).

![Lamp and has stand on the baseline. Wicks follows the object divider with three on a slant under it. Large parentheses surround the fork of brain, blood and breath, with x and and beside its dash.](compound-appositive-panel.svg)

## Subjective complement

"The little garden looks very lovely." *Lovely* describes the garden
after the linking verb *looks*: a subjective complement, written on the
baseline after the verb behind a short line that stands on the baseline
and leans back toward the subject, as *Higher Lessons* (p. 51) draws it.
The line rises as the object divider does, along the slants' slope
reversed. *Very* hangs on a slant under *lovely*, as an adverb hangs
under a verb. Analysis: [subjective-complement.json](subjective-complement.json).

![garden and looks on the baseline, The and little under garden; lovely behind a short line leaning back toward the subject, very on a slant under lovely](subjective-complement-panel.svg)

## Compound complement

"The road was long and dusty." The complement is compound: a fork that
opens after the leaning line, its dashed line carrying "and", as the
*Key* (p. 51) draws one. Analysis:
[compound-complement.json](compound-complement.json).

![road and was on the baseline, The under road; then the leaning line and a fork of long and dusty, and on its dashed line](compound-complement-panel.svg)

## Shared complement

"The bread looked and smelled fresh." Both verbs take *fresh*: the fork
of the predicate closes again before the leaning line, and *fresh*
follows it once, as a shared object follows its fork (the *Key*, p. 53).
Analysis: [shared-complement.json](shared-complement.json).

![bread on the baseline, The under it; a fork of looked and smelled that closes again, and on its dashed line; then fresh behind the leaning line](shared-complement-panel.svg)

## Objective complement

"The members elected Mary captain." *Captain* completes *elected* and
names Mary: an objective complement. Reed and Kellogg write it before the
object; Pinnule writes it after the object (decision 0002), behind the
same leaning line, which leans back toward the object. Analysis:
[objective-complement.json](objective-complement.json).

![members, elected and Mary on the baseline, The under members, Mary behind the object divider; captain behind the leaning line](objective-complement-panel.svg)

## Relative clause

"The girl who painted the fence smiled." *Who painted the fence* is a
clause that describes *girl*. It gets a baseline of its own below the
sentence's, drawn lighter, and a dashed line runs down and to the right
from under *girl* to the line holding *who*, the clause's subject, as
*Higher Lessons* (p. 102) draws it. Analysis:
[relative-clause.json](relative-clause.json).

![girl and smiled on the baseline, The under girl; below, a lighter baseline with who, painted and fence, the under fence, and a dashed line from under girl down to the end of who's stretch](relative-clause-panel.svg)

## Relative pronoun as object

"The kite that Tom flew soared." Here *that* is the object of *flew*, so
the dashed line ends at the right end of the object's stretch, just
before the clause's line ends. Analysis:
[relative-object.json](relative-object.json).

![kite and soared on the baseline, The under kite; below, a lighter baseline with Tom, flew and that, and a dashed line from under kite down to the end of that's stretch](relative-object-panel.svg)

## Relative pronoun as a phrase's object

"The bench on which we sat creaked." *Which* is the object of *on*, a
phrase on *sat*; the dashed line ends at the right end of the phrase's
line, which holds *which* (*Higher Lessons*, p. 103). Analysis:
[relative-phrase-object.json](relative-phrase-object.json).

![bench and creaked on the baseline, The under bench; below, a lighter baseline with we and sat, on on a slant under sat and which on its line, and a dashed line from under bench down to the end of which's line](relative-phrase-object-panel.svg)

## Understood relative pronoun

"The song we heard pleased everyone." The relative pronoun is left out
of the sentence; the diagram writes it in parentheses, "(that)", as the
object of *heard*, and the dashed line runs to it as to a written one.
Analysis: [understood-relative.json](understood-relative.json).

![song, pleased and everyone on the baseline, The under song; below, a lighter baseline with we, heard and (that), and a dashed line from under song down to the end of (that)'s stretch](understood-relative-panel.svg)

## Relative possessive

"The boy whose kite soared laughed." *Whose* tells whose kite, and
hangs on a slant under *kite*, the clause's subject. The dashed line
from under *boy* cannot end on that slant, which it runs beside, so it
ends left of the clause, and a dashed leg runs right from there to the
slant's middle (*Higher Lessons*, p. 104). Analysis:
[relative-possessive.json](relative-possessive.json).

![boy and laughed on the baseline, The under boy; below, a lighter baseline with kite and soared, whose on a slant under kite, a dashed line from under boy down to the left of the clause, and a dashed leg from there to the middle of whose's slant](relative-possessive-panel.svg)

## Relative adverb

"The field where we played flooded." *Where* tells where of *played*.
It stands on a slant above the clause's line, its foot before *played*,
and the dashed line from under *field* continues that slant in a straight
line (*Higher Lessons*, p. 106). Analysis:
[relative-adverb.json](relative-adverb.json).

![field and flooded on the baseline, The under field; below, a lighter baseline with we and played, where on a slant standing above the line before played, and a dashed line from under field continuing that slant](relative-adverb-panel.svg)

## Alternatives

"French teachers protest." Two readings: *French* as an adjective
(teachers who are French), or as an attributive noun (teachers of French).
Analysis: [alternatives.json](alternatives.json).

![First reading, French as an adjective: French on a slant under teachers](alternatives/1-panel.svg)

First reading: *French* as an adjective.

![Second reading, French as an attributive noun: French on a slant under teachers](alternatives/2-panel.svg)

Second reading: *French* as an attributive noun. Reed–Kellogg notation
draws an adjective and an attributive noun on the same slant, so the two
drawings are identical, byte for byte. The analyses differ, in the
category of *French*; the drawings do not.
