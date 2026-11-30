-- =====================================================================
--  Julegave 2026 – database
--  Kjør hele denne filen i Supabase → SQL Editor. Kjør deretter seed.sql.
--
--  Sikkerhet: Alle tabeller har RLS slått på UTEN policies, så den
--  offentlige anon-nøkkelen kan ikke lese noe direkte. All tilgang går
--  via funksjonene nederst (security definer), som sjekker token,
--  fasit og klokkeslett på serveren.
-- =====================================================================

create table if not exists settings (
  id            int primary key default 1 check (id = 1),
  reveal_at     timestamptz not null,          -- når avsløringen åpner
  votes_close_at timestamptz                   -- valgfritt: når avstemningen stenger
);

create table if not exists households (
  id          text primary key,                -- f.eks. 'sarah'
  name        text not null,                   -- vises i appen
  token       text not null unique,            -- hemmelig kode i QR-lenken
  greeting    text,                            -- personlig hilsen på forsiden
  sort        int not null default 0,
  solved_at   timestamptz
);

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

alter table settings          enable row level security;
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

create or replace function is_revealed() returns boolean
language sql stable security definer set search_path = public as $$
  select now() >= (select reveal_at from settings where id = 1)
$$;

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
      'solved',  (select count(*) from households where solved_at is not null),
      'total',   (select count(*) from households),
      'families', (select jsonb_agg(jsonb_build_object('name', name, 'solved', solved_at is not null) order by sort)
                   from households)
    ),
    'server_now', now(),
    'reveal_at', (select reveal_at from settings where id = 1),
    'revealed', is_revealed()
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
      update households set solved_at = now() where id = h.id;
    end if;
  end if;

  return jsonb_build_object('correct', ok, 'quiz_solved', ok and remaining = 0);
end $$;

-- Selve avsløringen. Returnerer ingenting før quizen er løst OG klokka har passert reveal_at.
create or replace function get_reveal(p_token text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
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
  if not is_revealed() then
    return jsonb_build_object('error', 'too_early');
  end if;

  return jsonb_build_object(
    'household_id', h.id,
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
               'period_id', v.period_id,
               'wish', v.wish
             ) order by hh.sort, m.sort)
      from members m
      join households hh on hh.id = m.household_id
      left join votes v on v.member_id = m.id)
  );
end $$;

-- Lagrer (eller endrer) én persons stemme. Kun for medlemmer av egen familie.
create or replace function cast_vote(p_token text, p_member_id int, p_destination_id text,
                                     p_period_id text, p_wish text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  h households;
  closes timestamptz;
begin
  h := household_for_token(p_token);
  if h.id is null then
    return jsonb_build_object('error', 'invalid_token');
  end if;
  if h.solved_at is null or not is_revealed() then
    return jsonb_build_object('error', 'locked');
  end if;
  select votes_close_at into closes from settings where id = 1;
  if closes is not null and now() > closes then
    return jsonb_build_object('error', 'closed');
  end if;
  if not exists (select 1 from members where id = p_member_id and household_id = h.id) then
    return jsonb_build_object('error', 'wrong_household');
  end if;

  insert into votes (member_id, destination_id, period_id, wish, updated_at)
  values (p_member_id, p_destination_id, p_period_id, nullif(trim(p_wish), ''), now())
  on conflict (member_id) do update
    set destination_id = excluded.destination_id,
        period_id      = excluded.period_id,
        wish           = excluded.wish,
        updated_at     = now();

  return jsonb_build_object('ok', true);
end $$;

-- Bare API-funksjonene skal kunne kalles fra appen.
revoke all on function household_for_token(text) from public, anon, authenticated;
revoke all on function is_revealed() from public, anon, authenticated;
grant execute on function get_state(text)                         to anon;
grant execute on function check_answer(text, int, text)           to anon;
grant execute on function get_reveal(text)                        to anon;
grant execute on function cast_vote(text, int, text, text, text)  to anon;
