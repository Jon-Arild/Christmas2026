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
  ('sarah',             'Sarah',       false, 1);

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
   'TODO: hint', array['nisse']);

-- ---------------------------------------------------------------------
--  De tre forslagene til reisemål
-- ---------------------------------------------------------------------
insert into destinations (id, title, tagline, description, image_url, sort) values
  ('forslag-a', 'TODO: Reisemål A', 'TODO: Kort slagord',
   'TODO: 2–3 setninger om hva vi gjør der, hvor vi bor og hva barna kan glede seg til.',
   'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1200&q=70', 1),
  ('forslag-b', 'TODO: Reisemål B', 'TODO: Kort slagord',
   'TODO: 2–3 setninger om hva vi gjør der, hvor vi bor og hva barna kan glede seg til.',
   'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?w=1200&q=70', 2),
  ('forslag-c', 'TODO: Reisemål C', 'TODO: Kort slagord',
   'TODO: 2–3 setninger om hva vi gjør der, hvor vi bor og hva barna kan glede seg til.',
   'https://images.unsplash.com/photo-1499856871958-5b9627545d1a?w=1200&q=70', 3);

-- ---------------------------------------------------------------------
--  Tidspunkt
-- ---------------------------------------------------------------------
insert into periods (id, label, detail, sort) values
  ('august', 'Andre uke i august', 'Uke 32 · 9.–15. august 2027', 1),
  ('uke40',  'Uke 40',             '4.–10. oktober 2027', 2);
