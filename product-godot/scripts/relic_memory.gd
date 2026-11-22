extends RefCounted
## The relic memory — content held apart from the code that shows it.
##
## Mirrors product/src/data/relic-memory.js so the two builds tell the same story
## word for word. When the writing changes, both files change together.
##
## The closing line deliberately stops before the engraved characters: they are shown
## as an image (assets/engraving.png), because a CJK typeface is 15-30 MB and this
## build is already 9.6 MB gzipped. Three glyphs are 5.8 KB as a texture.

const TITLE := "A locket on the shelf"

const PHOTO := "Three figures: a man and a woman standing close, the child held between them. The print has gone the colour of weak tea."

const LINES := [
	"The clasp gives on the second try.",
	"The gold has worn black at the edges, where a thumb would have rested.",
	"A man. A woman. A child held between them, both their hands on her.",
	"All three are smiling. Properly smiling, not for the camera.",
	"The child looks up and out, straight at whoever is holding the camera.",
	"You know that face.",
	"A circle beside her left eye. Small as a thumbprint.",
	"You have the same circle. In the same place. You have had it your whole life.",
]

## The engraving is the last beat, so it gets its own moment rather than a line in
## the sequence: she turns the locket over after the memory has landed.
const CLOSING := "You turn it over. Someone has scratched three characters into the back:"

const SECONDS_PER_LINE := 1.9      # was 2.8: six lines took 17 s before the last one landed
const HOLD_AT_END := 5.0
