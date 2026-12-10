-- =====================================================================
--  Julegave 2026 – innhold
--  Kjør etter schema.sql. Filen kan kjøres på nytt: den sletter og
--  legger inn alt innhold på nytt (stemmer og quiz-fremdrift nullstilles).
--
-- =====================================================================

truncate answer_log, votes, solved_questions, questions, members, destinations, periods, households, settings restart identity cascade;

-- Avsløringen åpner julaften kl. 21:00 norsk tid.
-- TIPS FOR TESTING: sett reveal_at til et tidspunkt i fortiden, test, og sett tilbake.
-- admin_token: den hemmelige delen av lenken til admin-dashbordet (?admin=...)
insert into settings (id, reveal_at, votes_close_at, admin_token)
values (1, '2026-12-24 21:00:00+01', null, 'i8by9grmr458kt47');

-- ---------------------------------------------------------------------
--  Familiene. token = den hemmelige delen av QR-lenken (?k=...)
-- ---------------------------------------------------------------------
insert into households (id, name, token, greeting, sort) values
  ('christopher-trine', 'Christopher, Trine, Hedda og Theo', 'grnefpc884yj',
   'God jul, Christopher, Trine, Hedda og Theo! Denne gaven må dere jobbe litt for …', 1),
  ('madelen-chris', 'Madelen, Chris, Leah, Ada, Eliah og Noah', 'apgp8waqwcdv',
   'God jul, Madelen, Chris, Leah, Ada, Eliah og Noah! Denne gaven må dere jobbe litt for …', 2),
  ('emilie-tommy', 'Emilie, Tommy, Sanna, Linnea og Lavrans', 'gcfe3qn2qj5r',
   'God jul, Emilie, Tommy, Sanna, Linnea og Lavrans! Denne gaven må dere jobbe litt for …', 3),
  ('jonathan-nelly', 'Jonathan og Nelly', '2e2cej68d8j3',
   'God jul, Jonathan og Nelly! Denne gaven må dere jobbe litt for …', 4),
  ('sarah', 'Sarah', 'ybmk7bw5x7dv',
   'God jul, Sarah! Denne gaven må du jobbe litt for …', 5);

-- Testfamilien: for mamma og pappa. Kan kjøres når som helst – nedtellingen er 20 sekunder
-- etter at quizen er løst. Teller ikke med i fremdriften eller stemmene til de andre.
insert into households (id, name, token, greeting, sort, is_test, reveal_at_override) values
  ('test', 'Testfamilien', 'pb9d6ni6pk7a',
   'God jul, Testfamilien! Her kan dere prøve hele løpet så mange ganger dere vil.', 99,
   true, '2100-01-01');

-- ---------------------------------------------------------------------
--  Personer (hver person stemmer selv – foreldre stemmer for de minste)
-- ---------------------------------------------------------------------
insert into members (household_id, name, is_child, sort) values
  ('christopher-trine', 'Christopher', false, 1),
  ('christopher-trine', 'Trine',       false, 2),
  ('christopher-trine', 'Hedda',       true,  3),
  ('christopher-trine', 'Theo',        true,  4),
  ('madelen-chris',     'Madelen',     false, 1),
  ('madelen-chris',     'Chris',       false, 2),
  ('madelen-chris',     'Leah',        true,  3),
  ('madelen-chris',     'Ada',         true,  4),
  ('madelen-chris',     'Eliah',       true,  5),
  ('madelen-chris',     'Noah',        true,  6),
  ('emilie-tommy',      'Emilie',      false, 1),
  ('emilie-tommy',      'Tommy',       false, 2),
  ('emilie-tommy',      'Sanna',       true,  3),
  ('emilie-tommy',      'Linnea',      true,  4),
  ('emilie-tommy',      'Lavrans',     true,  5),
  ('jonathan-nelly',    'Jonathan',    false, 1),
  ('jonathan-nelly',    'Nelly',       false, 2),
  ('sarah',             'Sarah',       false, 1),
  ('test',              'Mamma (test)', false, 1),
  ('test',              'Pappa (test)', false, 2),
  ('test',              'Barnebarn (test)', true, 3);

-- ---------------------------------------------------------------------
--  Quiz – 4 spørsmål per familie.
--  accepted_answers: alle varianter som skal godtas. Store/små bokstaver,
--  tegnsetting og ekstra mellomrom ignoreres automatisk.
-- ---------------------------------------------------------------------
insert into questions (household_id, position, prompt, hint, accepted_answers) values
  -- Christopher & Trine
  ('christopher-trine', 1, 'Hvor mange gaver får man til sammen i «The Twelve Days of Christmas» – alle tolv dagene lagt sammen?',
   'Dag 1: 1 gave. Dag 2: 1 + 2 = 3 gaver. Dag 3: 1 + 2 + 3 = 6 … Legg sammen alle tolv dagene.', array['364']),
  ('christopher-trine', 2, 'Hva har et hode og en hale, men ingen kropp?',
   'Du kan kaste den for å avgjøre noe.', array['mynt', 'mynten', 'en mynt', 'krone', 'kronestykke', 'pengestykke']),
  ('christopher-trine', 3, 'Stokk om bokstavene til et juleord: K – E – R – P – A – E – P – K – E – P',
   'Den kan formes som hjerter, griser og hus – og bakes i ovnen.', array['pepperkake', 'pepperkaker', 'pepperkaka', 'pepperkaken']),
  ('christopher-trine', 4, 'Hvilket år ble filmen «Tre nøtter til Askepott» laget?',
   'Tidlig på 1970-tallet. Svaret er et årstall.', array['1973']),

  -- Madelen & Chris
  ('madelen-chris', 1, '«Glade jul» er en oversettelse av en østerriksk julesang. Hva heter den på originalspråket?',
   'Tysk. Første ord betyr «stille».', array['stille nacht', 'stille nacht heilige nacht', 'stillenacht']),
  ('madelen-chris', 2, 'En far og sønnen hans er til sammen 36 år. Faren er 30 år eldre enn sønnen. Hvor gammel er sønnen?',
   'Svaret er ikke 6!', array['3', 'tre', '3 år', 'tre år']),
  ('madelen-chris', 3, 'Hvilket årstall er MMXXVII?',
   'M = 1000, X = 10, V = 5, I = 1.', array['2027']),
  ('madelen-chris', 4, 'Hvem komponerte balletten «Nøtteknekkeren»?',
   'Russisk komponist som også skrev «Svanesjøen».', array['tsjajkovskij', 'tsjaikovskij', 'tchaikovsky', 'tchaikovskij', 'tsjaikovsky', 'tjajkovskij', 'tjaikovskij', 'tchaikowsky', 'pjotr tsjajkovskij', 'pjotr iljitsj tsjajkovskij']),

  -- Emilie & Tommy
  ('emilie-tommy', 1, 'Hvor mange armer har et snøkrystall?',
   'Et partall mellom 4 og 8.', array['6', 'seks']),
  ('emilie-tommy', 2, 'Hva er neste tall i rekken: 1, 1, 2, 3, 5, 8, 13, …?',
   'Legg sammen de to forrige tallene.', array['21', 'tjueen', 'tjueén', 'enogtjue']),
  ('emilie-tommy', 3, 'Stokk om bokstavene til et juleord: T – E – J – R – L – E – U',
   'Det står i stua og pyntes.', array['juletre', 'juletreet', 'juletrær']),
  ('emilie-tommy', 4, 'I hvilken finsk by ligger «Julenissens landsby», rett på polarsirkelen?',
   'Hovedstaden i finsk Lappland. Begynner på R.', array['rovaniemi']),

  -- Jonathan & Nelly
  ('jonathan-nelly', 1, 'Sankt Nikolas – opphavet til julenissen – var biskop i byen Myra. Hvilket land ligger Myra i i dag?',
   'Landet ligger både i Europa og Asia.', array['tyrkia', 'türkiye', 'turkiye', 'tyrkiet']),
  ('jonathan-nelly', 2, 'Jo flere du tar, jo flere legger du igjen. Hva er det?',
   'Se ned i snøen.', array['fotspor', 'fotsporene', 'fotspor i snøen', 'skritt', 'fottrinn', 'spor']),
  ('jonathan-nelly', 3, 'Hvilket år ble «Stille Nacht» («Glade jul») fremført for første gang?',
   'Tidlig på 1800-tallet – årstallet består av to like halvdeler.', array['1818']),
  ('jonathan-nelly', 4, 'Stokk om bokstavene til et juleord: N – J – E – S – T – U – E – L – R – J – E',
   'Den lyser i vinduet eller på toppen av treet.', array['julestjerne', 'julestjerna', 'julestjernen', 'julestjerner']),

  -- Sarah
  ('sarah', 1, 'Hvilket år ble den første episoden av «Jul i Skomakergata» vist på NRK?',
   'Slutten av 1970-tallet.', array['1979']),
  ('sarah', 2, 'Jeg blir kortere jo lenger jeg lever. Hva er jeg?',
   'Du tenner meg i adventstida.', array['lys', 'et lys', 'lyset', 'stearinlys', 'stearinlyset', 'kubbelys', 'telys', 'adventslys']),
  ('sarah', 3, 'Hvilken dato feires Luciadagen?',
   'Midt i adventstida – med lussekatter og lystog.', array['13 desember', '13', '13des', '13 des', 'trettende desember', '1312']),
  ('sarah', 4, 'Stokk om bokstavene til noe søtt: G – S – I – R – A – M – N – I – P – S – A – R',
   'Den deles ut til den som finner mandelen.', array['marsipangris', 'marsipangrisen', 'marsipangriser']),

  -- Testfamilien
  ('test', 1, 'Testspørsmål 1: Hvor mange barnebarn har dere?',
   'Svaret er 9.', array['9', 'ni']),
  ('test', 2, 'Testspørsmål 2: Skriv «nisse» (prøv gjerne et feil svar først for å se hintet)',
   'Svaret er nisse.', array['nisse']),
  ('test', 3, 'Testspørsmål 3: Hva blir våtere jo mer det tørker?',
   'Svaret er håndkle.', array['håndkle', 'håndkleet', 'et håndkle', 'handkle']);

-- ---------------------------------------------------------------------
--  Reisemål: tre forslag + «eget forslag».
--  images: bildegalleri (url + kreditering). Paris og Garda: Unsplash. Šibenik: bilder fra
--  tilbudet fra Signaturreise (ligger i public/destinations/).
--  Uten bilder vises et fargefelt med emojien. Egne bilder kan lastes opp til Supabase Storage.
-- ---------------------------------------------------------------------
insert into destinations (id, title, tagline, description, emoji, highlights, transport, images, is_custom, sort) values
  ('paris', 'Paris & Disneyland', 'Eventyrslott, Frost-verden og Eiffeltårnet',
   'Vi leier et stort hus på landet øst for Paris, en kort kjøretur fra Disneyland Paris, så hele gjengen bor samlet. Vi har dager i begge parkene: Disneyland Park med slottet, og Disney Adventure World med den nye Frost-verdenen. En dag tar vi toget inn til Paris.',
   '🏰',
   array['Stort hus for hele gjengen', 'To Disney-parker', 'Frost-verdenen (åpnet 2026)', 'Eiffeltårnet og båttur på Seinen'],
   'Leiebil til parkene og butikken – tog inn til Paris (bilen blir stående)',
   '[{"url": "https://images.unsplash.com/photo-1534964542054-81ea785bde49?auto=format&fit=crop&w=1200&q=70", "credit": "42 North / Unsplash"}, {"url": "https://images.unsplash.com/photo-1597377779407-9c5b693b60eb?auto=format&fit=crop&w=1200&q=70", "credit": "Kitera Dent / Unsplash"}, {"url": "https://images.unsplash.com/photo-1568402028652-297e5f6fd07d?auto=format&fit=crop&w=1200&q=70", "credit": "Alex Azabache / Unsplash"}]'::jsonb, false, 1),
  ('garda', 'Gardasjøen & Gardaland', 'Berg-og-dal-bane, LEGO-vannpark og bading',
   'Vi leier et stort hus ved Gardasjøen i Nord-Italia – kanskje med basseng – så hele gjengen bor samlet. Gardaland, Italias største fornøyelsespark, ligger rett ved sjøen. Resten av dagene bader vi, tar båten mellom de små byene og spiser pizza og is.',
   '🎢',
   array['Stort hus ved sjøen', 'Gardaland fornøyelsespark', 'LEGOLAND Water Park og SEA LIFE-akvarium', 'Båttur til borgbyen Sirmione'],
   'Leiebil – kort vei til Gardaland, og båtene går mellom byene rundt sjøen',
   '[{"url": "https://images.unsplash.com/photo-1582668794373-7660b0169034?auto=format&fit=crop&w=1200&q=70", "credit": "Mariana Sandulovych / Unsplash"}, {"url": "https://images.unsplash.com/photo-1751392420922-99f4a09b5442?auto=format&fit=crop&w=1200&q=70", "credit": "Micaela Parente / Unsplash"}, {"url": "https://images.unsplash.com/photo-1582668189014-0fe7cd61d15c?auto=format&fit=crop&w=1200&q=70", "credit": "Mariana Sandulovych / Unsplash"}]'::jsonb, false, 2),
  ('sibenik', 'Kroatia – Šibenik & Amadria Park', 'Badeland, villa med basseng og Krka-fossene',
   'Vi bor i villaer med eget oppvarmet basseng og badstue på Amadria Park – et stort feriested helt nede ved sjøen like utenfor Šibenik. Her er strender, Aquapark Dalmatia med vannsklier og lazy river, restauranter og en gammel dalmatisk landsby, alt innen gåavstand. En dag tar vi båt til fossene i Krka nasjonalpark, og en kveld spiser vi middag i gamlebyen i Šibenik.',
   '⛵',
   array['Villaer med eget oppvarmet basseng og badstue', 'Aquapark Dalmatia – vannsklier og lazy river', 'Båttur til fossene i Krka nasjonalpark', 'Middag i gamlebyen i Šibenik'],
   'Fly Oslo–Split og privat transport til resorten (ca. 50 min) – alt annet ligger innen gåavstand',
   '[{"url": "/destinations/sibenik-1.jpg", "credit": "Signaturreise"}, {"url": "/destinations/sibenik-2.jpg", "credit": "Signaturreise"}, {"url": "/destinations/sibenik-3.jpg", "credit": "Signaturreise"}, {"url": "/destinations/sibenik-4.jpg", "credit": "Signaturreise"}, {"url": "/destinations/sibenik-5.jpg", "credit": "Signaturreise"}]'::jsonb, false, 3),
  ('eget', 'Eget forslag', 'Har dere en bedre idé?',
   'Velg dette og skriv inn hvor dere heller vil. Alle forslag blir tatt på alvor!',
   '✨', null, null, null, true, 4);

-- ---------------------------------------------------------------------
--  Tidspunkt
-- ---------------------------------------------------------------------
insert into periods (id, label, detail, sort) values
  ('august', 'Andre uke i august', 'Uke 32 · 9.–15. august 2027', 1),
  ('uke40',  'Uke 40',             '4.–10. oktober 2027', 2);
