# Julegave 2026 – familieturen 🎁

En QR-kode i gaven → personlig quiz → låst til julaften kl. 21:00 → avsløring og avstemning om reisemål og tidspunkt.

## Slik fungerer det

1. Hver av de fem familiene får sin egen QR-kode med en hemmelig lenke (`?k=...`).
2. Lenken åpner en quiz med 4 spørsmål laget for den familien. Hint vises etter første feilsvar.
3. Når quizen er løst kommer de til en nedtelling og ser hvor mange av de andre familiene som er ferdige.
4. Julaften kl. 21:00 åpnes gaven: «Vi skal på tur», tre forslag til reisemål og to tidspunkt.
5. Hver person stemmer på reisemål (eller skriver inn et eget forslag) og tidspunkt, og kan legge igjen et ønske. Alle ser stillingen live.

**Sikkerhet:** Fasit, reisemål og tidslåsen ligger kun i Supabase. Appen får ikke se innholdet før serveren
har sjekket at quizen er løst og at klokka har passert 21:00, så det hjelper ikke å stille på klokka på telefonen
eller kikke i koden.

## Oppsett (ca. 20 min)

1. **Supabase:** Lag et nytt prosjekt. Åpne SQL Editor og kjør `supabase/schema.sql`, deretter `supabase/seed.sql`.
2. **GitHub:** Lag et **privat** repo (tokenene ligger i koden) og push denne mappen.
3. **Vercel:** Importer repoet. Legg inn `VITE_SUPABASE_URL` og `VITE_SUPABASE_ANON_KEY` under Environment Variables.
4. **QR-koder:** `npm install` og `npm run qr -- https://din-adresse.vercel.app` → PNG og SVG i `qr/`.

Lokalt: `cp .env.example .env.local`, fyll inn, `npm install`, `npm run dev`.

## Innhold å fylle inn (`supabase/seed.sql`)

- Spørsmål merket **TODO** (2 per familie). `accepted_answers` kan inneholde flere varianter.
- De tre reisemålene: tittel, slagord, beskrivelse og bilde-URL.
- Hilsenen til hver familie, om dere vil gjøre den mer personlig.

Seed-filen kan kjøres på nytt etter endringer. Den nullstiller alt, også stemmer og quiz-fremdrift, så **ikke kjør den etter julaften**.
For endringer etter julaften: bruk Table Editor i Supabase.

## Testing – testfamilien

Bruk testlenken når som helst: `https://julegave2026-ludvigsen.vercel.app/?k=pb9d6ni6pk7a`

- Quizen har 3 spørsmål (svar: **9**, **nisse**, **håndkle**).
- Etter quizen kommer en nedtelling på 20 sekunder, og deretter avsløringen og avstemningen.
- En gul linje øverst viser at du er i testmodus. Knappen **Start på nytt** nullstiller testen.
- Testfamilien teller ikke med i fremdriften, og stemmene vises ikke for de andre.

Vil du teste en ekte familie, kan du nullstille den etterpå:

```sql
delete from solved_questions where household_id = 'sarah';
update households set solved_at = null where id = 'sarah';
delete from votes where member_id in (select id from members where household_id = 'sarah');
```

Sjekk QR-kodene med flere telefoner (iPhone og Android) etter at de er skrevet ut.

## Etter julaften

- Steng avstemningen: `update settings set votes_close_at = now();`
- Se resultatet: `select * from votes join members on members.id = votes.member_id;`
