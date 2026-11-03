// ---------------------------------------------------------------------------
// THE RELIC MEMORY - PM-AUTHORED CONTENT
//
// This file is yours. Everything here is the writing that the memory overlay
// displays when the protagonist picks up the locket. The engine reads it; no
// code needs to change when you edit the text.
//
// Drafted by Kwok Tsz Fung, 30 October 2026, from the nine beats supplied.
// Rewritten for voice and tense - the beats are unchanged.
//
// What each field does:
//   title      - heading at the top of the overlay
//   photo      - the caption under the photograph
//   lines      - the memory, revealed one line at a time
//   closing    - held after the reveal completes
//   signature  - attribution, small at the bottom
// ---------------------------------------------------------------------------

export const RELIC_MEMORY = {
  title: 'A locket on the shelf',

  photo: 'Three figures: a man and a woman standing close, the child held between them. The print has gone the colour of weak tea.',

  lines: [
    'The clasp gives on the second try.',
    'The gold has worn black at the edges, where a thumb would have rested.',
    'A man. A woman. A child held between them, both their hands on her.',
    'All three are smiling. Properly smiling, not for the camera.',
    'The child looks up and out, straight at whoever is holding the camera.',
    'You know that face.',
    'A circle beside her left eye. Small as a thumbprint.',
    'You have the same circle. In the same place. You have had it your whole life.',
  ],

  // The engraving is the last beat, so it gets its own moment rather than a line
  // in the sequence: she turns the locket over after the memory has landed.
  closing: 'You turn it over. Someone has scratched three characters into the back: 給豆豆.',

  signature: 'Written by Kwok Tsz Fung',
}

// Optional: the overlay's timing, in seconds per line.
export const MEMORY_PACING = {
  secondsPerLine: 2.8,
  holdAtEnd: 5.0,
}
