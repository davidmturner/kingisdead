import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// In development the game server runs separately, on port 8080.
export default defineConfig({
  plugins: [react()],
  server: {
    proxy: {
      '/api': { target: 'http://localhost:8080', ws: true },
    },
  },
})
