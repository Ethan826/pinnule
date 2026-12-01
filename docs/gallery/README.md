# Gallery

One drawing per construct Pinnule draws today, each from the analysis
beside it, exactly as `pinnule render` writes it in EB Garamond with the
reference style. An analysis with one alternative is drawn as
`<name>.svg`; one with several as `<name>/1.svg`, `<name>/2.svg` and so
on, as `pinnule render <name>.json --out-dir <name>` writes them. A test,
`scripts/gallery.test.mjs`, renders every analysis again and fails if any
file here differs. The [grammar primer](../grammar-primer.md) explains the
terms.

## Noun as subject

"Love conquers." A noun, *Love*, is the subject; the verb is one word, and
nothing modifies either. Analysis: [noun-subject.json](noun-subject.json).

![Love and conquers on one baseline, divided by a vertical line that crosses it](noun-subject.svg)

## Pronoun as subject

"She sings." A pronoun, *She*, is the subject, drawn where a noun would
be. Analysis: [pronoun-subject.json](pronoun-subject.json).

![She and sings on one baseline, divided by a vertical line](pronoun-subject.svg)

## Verb of several words

"Birds are singing." The verb's two words, *are singing*, are written
together after the divider. Analysis: [verb-phrase.json](verb-phrase.json).

![Birds, then are singing as one label after the divider](verb-phrase.svg)

## Article

"The bell rang." The article *The* hangs on a slant under *bell*.
Analysis: [article.json](article.json).

![bell and rang on the baseline, The on a slant under bell](article.svg)

## Adjective

"Tall trees sway." The adjective *Tall* hangs on a slant under *trees*.
Analysis: [adjective.json](adjective.json).

![trees and sway on the baseline, Tall on a slant under trees](adjective.svg)

## Attributive noun

"The cold November rain is falling." The noun *November* describes *rain*
and hangs under it beside the article and the adjective; the verb has two
words. Analysis: [attributive-noun.json](attributive-noun.json).

![rain and is falling on the baseline, The, cold and November on slants under rain](attributive-noun.svg)

## Adverb

"The leaves fall quietly." The adverb *quietly* hangs on a slant under
the verb *fall*. Analysis: [adverb.json](adverb.json).

![leaves and fall on the baseline, The under leaves, quietly under fall](adverb.svg)

## Adverb of an adjective

"A highly enjoyable entertainment was provided." (Reed and Kellogg,
*Higher Lessons in English*, Lesson 14, sentence 8; corpus C02.) The
adverb *highly* modifies the adjective *enjoyable*: it hangs on a slant
parallel to *enjoyable*'s, on its lower left, from a short leg that leaves
*enjoyable*'s slant partway down and runs left. Analysis:
[adverb-of-adjective.json](adverb-of-adjective.json).

![entertainment and was provided on the baseline, A and enjoyable on slants under entertainment, highly on a parallel slant joined to enjoyable's by a short leg to the left](adverb-of-adjective.svg)

## Adverb of an adverb

"The leaves fall very quietly." (*Higher Lessons*, Lesson 14, sentence 1;
corpus C01.) The adverb *very* modifies the adverb *quietly* and hangs
from its slant the same way. Analysis:
[adverb-of-adverb.json](adverb-of-adverb.json).

![leaves and fall on the baseline, The under leaves, quietly under fall, very on a parallel slant joined to quietly's by a short leg to the left](adverb-of-adverb.svg)

## Direct object

"Dogs chase cats." The direct object *cats* follows a short divider that
stands on the baseline without crossing it. Analysis:
[direct-object.json](direct-object.json).

![Dogs, chase and cats on one baseline, cats behind a short divider](direct-object.svg)

## Direct object with a modifier

"Clear thinking makes clear writing." Each adjective hangs under the noun
it describes, one under the subject and one under the object. Analysis:
[object-modifiers.json](object-modifiers.json).

![thinking, makes and writing on the baseline, Clear under thinking and clear under writing](object-modifiers.svg)

## Alternatives

"French teachers protest." Two readings: *French* as an adjective
(teachers who are French), or as an attributive noun (teachers of French).
Analysis: [alternatives.json](alternatives.json).

![First reading, French as an adjective: French on a slant under teachers](alternatives/1.svg)

First reading: *French* as an adjective.

![Second reading, French as an attributive noun: French on a slant under teachers](alternatives/2.svg)

Second reading: *French* as an attributive noun. Reed–Kellogg notation
draws an adjective and an attributive noun on the same slant, so the two
drawings are identical, byte for byte. The analyses differ, in the
category of *French*; the drawings do not.
