import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  // Served under /admin on the same site as the API; hash routing means no server rewrite is needed.
  base: '/admin/',
  plugins: [react()],
})
