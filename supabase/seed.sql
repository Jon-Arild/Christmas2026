-- =====================================================================
--  Julegave 2026 – innhold
--  Kjør etter schema.sql. Filen kan kjøres på nytt: den sletter og
--  legger inn alt innhold på nytt (stemmer og quiz-fremdrift nullstilles).
--
--  Alt merket TODO bør byttes ut før QR-kodene skrives ut.
-- =====================================================================

truncate votes, solved_questions, questions, members, destinations, periods, households, settings restart identity cascade;

-- Avsløringen åpner julaften kl. 21:00 norsk tid.
-- TIPS FOR TESTING: sett reveal_at til et tidspunkt i fortiden, test, og sett tilbake.
insert into settings (id, reveal_at, votes_close_at)
values (1, '2026-12-24 21:00:00+01', null);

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
  ('christopher-trine', 1, 'Hvor mange barnebarn har mamma og pappa til sammen?',
   'Tell alle sammen – også de som bor lengst unna 😉', array['9', 'ni']),
  ('christopher-trine', 2, 'Hva blir våtere jo mer det tørker?',
   'Du finner det på badet.', array['håndkle', 'håndkleet', 'et håndkle', 'handkle']),
  ('christopher-trine', 3, 'TODO: Et spørsmål bare dere kan svare på (f.eks. et ferieminne)',
   'TODO: hint', array['nisse']),
  ('christopher-trine', 4, 'TODO: Et spørsmål Hedda eller Theo kan svare på',
   'TODO: hint', array['nisse']),

  -- Madelen & Chris
  ('madelen-chris', 1, 'Hvor mange barn er det i familien deres?',
   'Tell rundt middagsbordet.', array['4', 'fire']),
  ('madelen-chris', 2, 'Hva har hals, men ikke hode?',
   'Den står ofte på bordet i julen.', array['flaske', 'flaska', 'flasken', 'en flaske']),
  ('madelen-chris', 3, 'TODO: Et spørsmål bare dere kan svare på (f.eks. et ferieminne)',
   'TODO: hint', array['nisse']),
  ('madelen-chris', 4, 'TODO: Et spørsmål Leah, Ada, Eliah eller Noah kan svare på',
   'TODO: hint', array['nisse']),

  -- Emilie & Tommy
  ('emilie-tommy', 1, 'Hvor mange barn har dere?',
   'Tell rundt middagsbordet.', array['3', 'tre']),
  ('emilie-tommy', 2, 'Hva går og går, men kommer aldri til døra?',
   'Den tikker.', array['klokke', 'klokka', 'klokken', 'en klokke', 'ur', 'uret']),
  ('emilie-tommy', 3, 'TODO: Et spørsmål bare dere kan svare på (f.eks. et ferieminne)',
   'TODO: hint', array['nisse']),
  ('emilie-tommy', 4, 'TODO: Et spørsmål Sanna, Linnea eller Lavrans kan svare på',
   'TODO: hint', array['nisse']),

  -- Jonathan & Nelly
  ('jonathan-nelly', 1, 'Hvor mange søsken har Jonathan?',
   'Tell alle, også de som stjal den siste julekaka.', array['4', 'fire']),
  ('jonathan-nelly', 2, 'Jo mer du tar av den, jo større blir den. Hva er det?',
   'Du kan grave det.', array['hull', 'hullet', 'et hull']),
  ('jonathan-nelly', 3, 'TODO: Et spørsmål bare dere kan svare på (f.eks. et ferieminne)',
   'TODO: hint', array['nisse']),
  ('jonathan-nelly', 4, 'TODO: Et spørsmål til',
   'TODO: hint', array['nisse']),

  -- Sarah
  ('sarah', 1, 'Hvor mange nieser og nevøer har du?',
   'Tell alle barnebarna.', array['9', 'ni']),
  ('sarah', 2, 'Hva har mange tenner, men biter aldri?',
   'Du bruker den om morgenen.', array['kam', 'kammen', 'en kam', 'glidelås']),
  ('sarah', 3, 'TODO: Et spørsmål bare du kan svare på (f.eks. et barndomsminne)',
   'TODO: hint', array['nisse']),
  ('sarah', 4, 'TODO: Et spørsmål til',
   'TODO: hint', array['nisse']),

  -- Testfamilien
  ('test', 1, 'Testspørsmål 1: Hvor mange barnebarn har dere?',
   'Svaret er 9.', array['9', 'ni']),
  ('test', 2, 'Testspørsmål 2: Skriv «nisse» (prøv gjerne et feil svar først for å se hintet)',
   'Svaret er nisse.', array['nisse']),
  ('test', 3, 'Testspørsmål 3: Hva blir våtere jo mer det tørker?',
   'Svaret er håndkle.', array['håndkle', 'håndkleet', 'et håndkle', 'handkle']);

-- ---------------------------------------------------------------------
--  Reisemål: tre forslag + «eget forslag».
--  images: bildegalleri (url + fotograf). Bildene er fra Unsplash (gratis å bruke).
--  Uten bilder vises et fargefelt med emojien. Egne bilder kan lastes opp til Supabase Storage.
-- ---------------------------------------------------------------------
insert into destinations (id, title, tagline, description, emoji, highlights, transport, images, is_custom, sort) values
  ('paris', 'Paris & Disneyland', 'Eventyrslott, Frost-verden og Eiffeltårnet',
   'Vi leier et stort hus på landet øst for Paris, en kort kjøretur fra Disneyland Paris, så hele gjengen bor samlet. Vi har dager i begge parkene: Disneyland Park med slottet, og Disney Adventure World med den nye Frost-verdenen. En dag tar vi toget inn til Paris.',
   '🏰',
   array['Stort hus for hele gjengen', 'To Disney-parker', 'Frost-verdenen (åpnet 2026)', 'Eiffeltårnet og båttur på Seinen'],
   'Leiebil til parkene og butikken – tog inn til Paris (bilen blir stående)',
   '[{"url": "https://images.unsplash.com/photo-1534964542054-81ea785bde49?auto=format&fit=crop&w=1200&q=70", "credit": "42 North"}, {"url": "https://images.unsplash.com/photo-1597377779407-9c5b693b60eb?auto=format&fit=crop&w=1200&q=70", "credit": "Kitera Dent"}, {"url": "https://images.unsplash.com/photo-1568402028652-297e5f6fd07d?auto=format&fit=crop&w=1200&q=70", "credit": "Alex Azabache"}]'::jsonb, false, 1),
  ('garda', 'Gardasjøen & Gardaland', 'Berg-og-dal-bane, LEGO-vannpark og bading',
   'Vi leier et stort hus ved Gardasjøen i Nord-Italia – kanskje med basseng – så hele gjengen bor samlet. Gardaland, Italias største fornøyelsespark, ligger rett ved sjøen. Resten av dagene bader vi, tar båten mellom de små byene og spiser pizza og is.',
   '🎢',
   array['Stort hus ved sjøen', 'Gardaland fornøyelsespark', 'LEGOLAND Water Park og SEA LIFE-akvarium', 'Båttur til borgbyen Sirmione'],
   'Leiebil – kort vei til Gardaland, og båtene går mellom byene rundt sjøen',
   '[{"url": "https://images.unsplash.com/photo-1582668794373-7660b0169034?auto=format&fit=crop&w=1200&q=70", "credit": "Mariana Sandulovych"}, {"url": "https://images.unsplash.com/photo-1751392420922-99f4a09b5442?auto=format&fit=crop&w=1200&q=70", "credit": "Micaela Parente"}, {"url": "https://images.unsplash.com/photo-1582668189014-0fe7cd61d15c?auto=format&fit=crop&w=1200&q=70", "credit": "Mariana Sandulovych"}]'::jsonb, false, 2),
  ('sicilia', 'Sicilia – Etna & Taormina', 'Vulkan, canyon og varmt hav',
   'Vi leier et stort hus på østkysten av Sicilia, nær Taormina, så hele gjengen bor samlet. Vi drar opp på Etna – Europas største aktive vulkan – og vasser i det iskalde elvevannet i Alcantara-canyonen. Resten av tiden: strand, snorkling og granita.',
   '🌋',
   array['Stort hus nær sjøen', 'Tur opp på vulkanen Etna', 'Alcantara-canyonen', 'Strendene ved Taormina og Isola Bella'],
   'Leiebil er nødvendig – Etna og canyonen ligger et stykke inn i landet',
   '[{"url": "https://images.unsplash.com/photo-1464703278390-df5b3f1f61b2?auto=format&fit=crop&w=1200&q=70", "credit": "Mick Tinbergen"}, {"url": "https://images.unsplash.com/photo-1559424092-88b61cb7a6c2?auto=format&fit=crop&w=1200&q=70", "credit": "Asa Rodger"}, {"url": "https://images.unsplash.com/photo-1680460643038-c4b9a84b7ab1?auto=format&fit=crop&w=1200&q=70", "credit": "Peppe Occhipinti"}]'::jsonb, false, 3),
  ('eget', 'Eget forslag', 'Har dere en bedre idé?',
   'Velg dette og skriv inn hvor dere heller vil. Alle forslag blir tatt på alvor!',
   '✨', null, null, null, true, 4);

-- ---------------------------------------------------------------------
--  Tidspunkt
-- ---------------------------------------------------------------------
insert into periods (id, label, detail, sort) values
  ('august', 'Andre uke i august', 'Uke 32 · 9.–15. august 2027', 1),
  ('uke40',  'Uke 40',             '4.–10. oktober 2027', 2);
