import Phaser from 'phaser'
import RuinStreet from './scenes/RuinStreet.js'

// AC1: cold start to a controllable character in under 10 seconds.
// No logo, no menu, no intro - the scene boots straight into play.
new Phaser.Game({
  type: Phaser.AUTO,
  parent: 'game',
  width: 1280,
  height: 720,
  pixelArt: true,
  roundPixels: true,
  backgroundColor: '#07080c',
  scale: {
    mode: Phaser.Scale.FIT,
    autoCenter: Phaser.Scale.CENTER_BOTH,
  },
  physics: {
    default: 'arcade',
    arcade: { gravity: { y: 0 }, debug: false },
  },
  scene: [RuinStreet],
})
