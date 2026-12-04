-- ============================================================================
-- 0052 — The statement lists only approved attendances
--
-- **What this migration is for.** `member_statement` feeds both the signed-in
-- statement and `public_statement`, which inherits the filter by calling it.
-- The ranking already counts only approved attendances since `0043`.
--
-- Same return type: no `drop`, so the grant from `0005` is kept.
-- ============================================================================

create or replace function member_statement(p_member_id uuid, p_year int)
returns table (
  entry_date  date,
  label       text,
  note        text,
  cause       text,
  points      int
)
language sql
stable
as $$
  select a.date, a.name, a.note, c.name, a.points
    from attendance at
    join activity a on a.id = at.activity_id
    -- `left join`: the global cause is optional, and most activities have none.
    left join global_cause c on c.id = a.global_cause_id
   where at.member_id = p_member_id
     -- REQ-031
     and at.status = 'approved'
     and a.lions_year = p_year
     and a.canceled_at is null
   order by a.date, a.name;
$$;

notify pgrst, 'reload schema';
