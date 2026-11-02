import { defineConfig } from 'vite'

// base './' keeps asset paths relative so the same build works on GitHub Pages
// (served from /<repo>/) and locally from the dev server.
export default defineConfig({
  base: './',
  publicDir: 'public',
  build: {
    outDir: 'dist',
    assetsInlineLimit: 0,
  },
  server: { port: 5173, strictPort: true },
})
