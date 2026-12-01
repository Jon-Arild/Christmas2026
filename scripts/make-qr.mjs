// Lager én QR-kode (PNG + SVG) per familie.
// Bruk:  npm run qr -- https://din-adresse.vercel.app
import { mkdir, writeFile } from 'node:fs/promises'
import QRCode from 'qrcode'

const base = process.argv[2]
if (!base || !base.startsWith('http')) {
  console.error('Oppgi adressen til siden, f.eks.: npm run qr -- https://julegave.vercel.app')
  process.exit(1)
}

// Må stemme med token-kolonnen i supabase/seed.sql
const households = {
  'christopher-trine': 'grnefpc884yj',
  'madelen-chris': 'apgp8waqwcdv',
  'emilie-tommy': 'gcfe3qn2qj5r',
  'jonathan-nelly': '2e2cej68d8j3',
  sarah: 'ybmk7bw5x7dv',
  test: 'pb9d6ni6pk7a', // testfamilien – ikke legg denne i en gave
}

await mkdir('qr', { recursive: true })
const opts = { errorCorrectionLevel: 'M', margin: 2, color: { dark: '#0b1530', light: '#ffffff' } }

for (const [name, token] of Object.entries(households)) {
  const url = `${base.replace(/\/$/, '')}/?k=${token}`
  await QRCode.toFile(`qr/${name}.png`, url, { ...opts, width: 1200 })
  await writeFile(`qr/${name}.svg`, await QRCode.toString(url, { ...opts, type: 'svg' }))
  console.log(`${name.padEnd(18)} ${url}`)
}
console.log('\nQR-kodene ligger i mappen qr/')
