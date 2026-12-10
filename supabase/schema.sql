-- =====================================================================
--  Julegave 2026 – database
--  Kjør hele denne filen i Supabase → SQL Editor, deretter seed.sql.
--  Filen kan kjøres flere ganger (oppdaterer eksisterende database).
--
--  Sikkerhet: Alle tabeller har RLS slått på UTEN policies, så den
--  offentlige anon-nøkkelen kan ikke lese noe direkte. All tilgang går
--  via funksjonene nederst (security definer), som sjekker token,
--  fasit og klokkeslett på serveren.
-- =====================================================================

create table if not exists settings (
  id             int primary key default 1 check (id = 1),
  reveal_at      timestamptz not null,         -- når avsløringen åpner
  votes_close_at timestamptz                   -- valgfritt: når avstemningen stenger
);

alter table if exists settings add column if not exists admin_token text;

create table if not exists households (
  id          text primary key,                -- f.eks. 'sarah'
  name        text not null,                   -- vises i appen
  token       text not null unique,            -- hemmelig kode i QR-lenken
  greeting    text,                            -- personlig hilsen på forsiden
  sort        int not null default 0,
  solved_at   timestamptz
);
-- Testfamilie: egen tidslås, teller ikke med hos de andre, kan nullstilles.
alter table households add column if not exists is_test boolean not null default false;
alter table households add column if not exists reveal_at_override timestamptz;
-- Til admin-dashbordet
alter table households add column if not exists first_activity_at timestamptz;
alter table households add column if not exists last_activity_at  timestamptz;
alter table households add column if not exists revealed_seen_at  timestamptz;

create table if not exists members (
  id            serial primary key,
  household_id  text not null references households(id) on delete cascade,
  name          text not null,
  is_child      boolean not null default false,
  sort          int not null default 0
);

create table if not exists questions (
  id               serial primary key,
  household_id     text not null references households(id) on delete cascade,
  position         int not null,
  prompt           text not null,
  hint             text,
  accepted_answers text[] not null,            -- alle svar som godtas
  unique (household_id, position)
);

create table if not exists solved_questions (
  household_id text not null references households(id) on delete cascade,
  question_id  int  not null references questions(id) on delete cascade,
  solved_at    timestamptz not null default now(),
  primary key (household_id, question_id)
);

create table if not exists destinations (
  id          text primary key,
  title       text not null,
  tagline     text,
  description text,
  image_url   text,
  sort        int not null default 0
);
alter table destinations add column if not exists emoji      text;
alter table destinations add column if not exists highlights text[];
alter table destinations add column if not exists is_custom  boolean not null default false;
alter table destinations add column if not exists images     jsonb;   -- [{ "url": ..., "credit": ... }]
alter table destinations add column if not exists transport  text;    -- hvordan vi kommer oss rundt

create table if not exists periods (
  id     text primary key,
  label  text not null,
  detail text,
  sort   int not null default 0
);

create table if not exists votes (
  member_id      int primary key references members(id) on delete cascade,
  destination_id text references destinations(id),
  period_id      text references periods(id),
  wish           text,
  updated_at     timestamptz not null default now()
);
alter table votes add column if not exists custom_destination text;

-- Logg over alle svarforsøk (til admin-dashbordet)
create table if not exists answer_log (
  id           bigserial primary key,
  household_id text not null references households(id) on delete cascade,
  question_id  int  not null references questions(id) on delete cascade,
  correct      boolean not null,
  created_at   timestamptz not null default now()
);

alter table settings          enable row level security;
alter table answer_log        enable row level security;
alter table households        enable row level security;
alter table members           enable row level security;
alter table questions         enable row level security;
alter table solved_questions  enable row level security;
alter table destinations      enable row level security;
alter table periods           enable row level security;
alter table votes             enable row level security;

-- ---------------------------------------------------------------------
--  Hjelpefunksjoner
-- ---------------------------------------------------------------------

-- Gjør svar sammenlignbare: små bokstaver, uten tegnsetting og doble mellomrom.
create or replace function normalize_answer(t text) returns text
language sql immutable as $$
  select trim(regexp_replace(
           regexp_replace(lower(coalesce(t, '')), '[[:punct:]]', '', 'g'),
           '\s+', ' ', 'g'))
$$;

create or replace function household_for_token(p_token text) returns households
language sql stable security definer set search_path = public as $$
  select * from households where token = lower(trim(p_token)) limit 1
$$;

-- Når avsløringen åpner for akkurat denne familien.
create or replace function reveal_time(h households) returns timestamptz
language sql stable security definer set search_path = public as $$
  select coalesce(h.reveal_at_override, (select reveal_at from settings where id = 1))
$$;

drop function if exists is_revealed();

-- ---------------------------------------------------------------------
--  API (kalles fra appen via supabase.rpc)
-- ---------------------------------------------------------------------

-- Status for én familie: hilsen, spørsmål (uten fasit), fremdrift og klokke.
create or replace function get_state(p_token text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  h households;
begin
  h := household_for_token(p_token);
  if h.id is null then
    return jsonb_build_object('error', 'invalid_token');
  end if;

  return jsonb_build_object(
    'household', jsonb_build_object('id', h.id, 'name', h.name, 'greeting', h.greeting),
    'is_test', h.is_test,
    'solved', h.solved_at is not null,
    'questions', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', q.id,
               'position', q.position,
               'prompt', q.prompt,
               'hint', q.hint,
               'solved', sq.question_id is not null
             ) order by q.position)
      from questions q
      left join solved_questions sq
        on sq.question_id = q.id and sq.household_id = h.id
      where q.household_id = h.id), '[]'::jsonb),
    'progress', jsonb_build_object(
      'solved',   (select count(*) from households where solved_at is not null and not is_test),
      'total',    (select count(*) from households where not is_test),
      'families', (select jsonb_agg(jsonb_build_object('name', name, 'solved', solved_at is not null) order by sort)
                   from households where not is_test)
    ),
    'server_now', now(),
    'reveal_at', reveal_time(h),
    'revealed', now() >= reveal_time(h)
  );
end $$;

-- Sjekker ett svar. Fasiten forlater aldri databasen.
create or replace function check_answer(p_token text, p_question_id int, p_answer text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  h households;
  ok boolean;
  remaining int;
begin
  h := household_for_token(p_token);
  if h.id is null then
    return jsonb_build_object('error', 'invalid_token');
  end if;

  select exists (
    select 1 from questions q, unnest(q.accepted_answers) a
    where q.id = p_question_id
      and q.household_id = h.id
      and normalize_answer(a) = normalize_answer(p_answer)
  ) into ok;

  if exists (select 1 from questions where id = p_question_id and household_id = h.id) then
    insert into answer_log (household_id, question_id, correct) values (h.id, p_question_id, ok);
  end if;
  update households
     set first_activity_at = coalesce(first_activity_at, now()),
         last_activity_at  = now()
   where id = h.id;

  if ok then
    insert into solved_questions (household_id, question_id)
    values (h.id, p_question_id)
    on conflict do nothing;

    select count(*) into remaining
    from questions q
    where q.household_id = h.id
      and not exists (select 1 from solved_questions s
                      where s.household_id = h.id and s.question_id = q.id);

    if remaining = 0 and h.solved_at is null then
      update households
         set solved_at = now(),
             -- Testfamilien får en kort nedtelling, så hele løpet kan sjekkes.
             reveal_at_override = case when is_test then now() + interval '20 seconds'
                                       else reveal_at_override end
       where id = h.id;
    end if;
  end if;

  return jsonb_build_object('correct', ok, 'quiz_solved', ok and remaining = 0);
end $$;

-- Selve avsløringen. Returnerer ingenting før quizen er løst OG klokka har passert avsløringstidspunktet.
create or replace function get_reveal(p_token text) returns jsonb
language plpgsql volatile security definer set search_path = public as $$
declare
  h households;
begin
  h := household_for_token(p_token);
  if h.id is null then
    return jsonb_build_object('error', 'invalid_token');
  end if;
  if h.solved_at is null then
    return jsonb_build_object('error', 'not_solved');
  end if;
  if now() < reveal_time(h) then
    return jsonb_build_object('error', 'too_early');
  end if;

  update households set revealed_seen_at = coalesce(revealed_seen_at, now()) where id = h.id;

  return jsonb_build_object(
    'household_id', h.id,
    'is_test', h.is_test,
    'votes_close_at', (select votes_close_at from settings where id = 1),
    'destinations', (select jsonb_agg(to_jsonb(d) order by d.sort) from destinations d),
    'periods',      (select jsonb_agg(to_jsonb(p) order by p.sort) from periods p),
    'members', (
      select jsonb_agg(jsonb_build_object(
               'id', m.id,
               'name', m.name,
               'is_child', m.is_child,
               'household_id', m.household_id,
               'household_name', hh.name,
               'destination_id', v.destination_id,
               'custom_destination', v.custom_destination,
               'period_id', v.period_id,
               'wish', v.wish
             ) order by hh.sort, m.sort)
      from members m
      join households hh on hh.id = m.household_id
      left join votes v on v.member_id = m.id
      -- Testfamiliens personer vises bare for testfamilien selv.
      where not hh.is_test or hh.id = h.id)
  );
end $$;

-- Lagrer (eller endrer) én persons stemme. Kun for medlemmer av egen familie.
drop function if exists cast_vote(text, int, text, text, text);
create or replace function cast_vote(p_token text, p_member_id int, p_destination_id text,
                                     p_period_id text, p_wish text default null,
                                     p_custom text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  h households;
  closes timestamptz;
  custom boolean;
begin
  h := household_for_token(p_token);
  if h.id is null then
    return jsonb_build_object('error', 'invalid_token');
  end if;
  if h.solved_at is null or now() < reveal_time(h) then
    return jsonb_build_object('error', 'locked');
  end if;
  select votes_close_at into closes from settings where id = 1;
  if closes is not null and now() > closes and not h.is_test then
    return jsonb_build_object('error', 'closed');
  end if;
  if not exists (select 1 from members where id = p_member_id and household_id = h.id) then
    return jsonb_build_object('error', 'wrong_household');
  end if;

  select is_custom into custom from destinations where id = p_destination_id;
  if custom and nullif(trim(p_custom), '') is null then
    return jsonb_build_object('error', 'custom_missing');
  end if;

  insert into votes (member_id, destination_id, custom_destination, period_id, wish, updated_at)
  values (p_member_id, p_destination_id,
          case when custom then left(trim(p_custom), 120) end,
          p_period_id, left(nullif(trim(p_wish), ''), 200), now())
  on conflict (member_id) do update
    set destination_id     = excluded.destination_id,
        custom_destination = excluded.custom_destination,
        period_id          = excluded.period_id,
        wish               = excluded.wish,
        updated_at         = now();

  update households set last_activity_at = now() where id = h.id;
  return jsonb_build_object('ok', true);
end $$;

-- Nullstiller testfamilien (virker bare for testfamilien).
create or replace function reset_test(p_token text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  h households;
begin
  h := household_for_token(p_token);
  if h.id is null or not h.is_test then
    return jsonb_build_object('error', 'not_test');
  end if;
  delete from solved_questions where household_id = h.id;
  delete from votes where member_id in (select id from members where household_id = h.id);
  delete from answer_log where household_id = h.id;
  update households
     set solved_at = null, reveal_at_override = '2100-01-01',
         first_activity_at = null, last_activity_at = null, revealed_seen_at = null
   where id = h.id;
  return jsonb_build_object('ok', true);
end $$;

-- Admin-dashbord for mamma og pappa: alt om alle familier. Krever admin_token fra settings.
create or replace function get_admin(p_admin_token text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  st settings;
begin
  select * into st from settings where id = 1;
  if st.admin_token is null or p_admin_token is null or st.admin_token <> trim(p_admin_token) then
    return jsonb_build_object('error', 'denied');
  end if;

  return jsonb_build_object(
    'server_now', now(),
    'reveal_at', st.reveal_at,
    'votes_close_at', st.votes_close_at,
    'destinations', (select jsonb_agg(jsonb_build_object('id', id, 'title', title, 'emoji', emoji) order by sort) from destinations),
    'periods', (select jsonb_agg(jsonb_build_object('id', id, 'label', label) order by sort) from periods),
    'households', (
      select jsonb_agg(jsonb_build_object(
        'id', h.id,
        'name', h.name,
        'is_test', h.is_test,
        'solved_at', h.solved_at,
        'first_activity_at', h.first_activity_at,
        'last_activity_at', h.last_activity_at,
        'revealed_seen_at', h.revealed_seen_at,
        'reveal_at', reveal_time(h),
        'questions', (
          select jsonb_agg(jsonb_build_object(
                   'position', q.position,
                   'prompt', q.prompt,
                   'solved', exists (select 1 from solved_questions s where s.household_id = h.id and s.question_id = q.id),
                   'wrong', (select count(*) from answer_log l where l.question_id = q.id and l.household_id = h.id and not l.correct),
                   'last_wrong', (select l.created_at from answer_log l where l.question_id = q.id and l.household_id = h.id and not l.correct order by l.created_at desc limit 1)
                 ) order by q.position)
          from questions q where q.household_id = h.id),
        'members', (
          select jsonb_agg(jsonb_build_object(
                   'name', m.name,
                   'is_child', m.is_child,
                   'destination_id', v.destination_id,
                   'custom_destination', v.custom_destination,
                   'period_id', v.period_id,
                   'wish', v.wish,
                   'voted_at', v.updated_at
                 ) order by m.sort)
          from members m left join votes v on v.member_id = m.id
          where m.household_id = h.id)
      ) order by h.is_test, h.sort)
      from households h)
  );
end $$;

-- Bare API-funksjonene skal kunne kalles fra appen.
revoke all on function household_for_token(text) from public, anon, authenticated;
revoke all on function reveal_time(households)  from public, anon, authenticated;
grant execute on function get_state(text)                               to anon;
grant execute on function check_answer(text, int, text)                 to anon;
grant execute on function get_reveal(text)                              to anon;
grant execute on function cast_vote(text, int, text, text, text, text)  to anon;
grant execute on function reset_test(text)                              to anon;
grant execute on function get_admin(text)                               to anon;
