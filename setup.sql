-- NCP Readiness Projects Monitoring: database setup
-- Paste all of this into Supabase > SQL Editor > New query, then click Run.

-- 1. Tables (each record is stored as JSON)
create table if not exists public.projects (id text primary key, data jsonb not null, updated_at timestamptz default now(), updated_by text);
create table if not exists public.issues   (like public.projects including all);
create table if not exists public.deps     (like public.projects including all);
create table if not exists public.actions  (like public.projects including all);
create table if not exists public.reports  (like public.projects including all);

-- 2. Team members: everyone you invite goes here. role = 'editor' can approve reports and delete; 'member' can add and edit.
create table if not exists public.members (email text primary key, role text not null default 'member' check (role in ('member','editor')));

-- 3. Security: only signed-in users listed in members can read or write
create or replace function public.is_member() returns boolean language sql stable security definer set search_path=public as $$
  select exists (select 1 from public.members where lower(email)=lower(auth.jwt()->>'email'))
$$;
create or replace function public.is_editor() returns boolean language sql stable security definer set search_path=public as $$
  select exists (select 1 from public.members where lower(email)=lower(auth.jwt()->>'email') and role='editor')
$$;

do $$ declare t text; begin
  foreach t in array array['projects','issues','deps','actions','reports'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists r_%1$s on public.%1$I', t);
    execute format('drop policy if exists i_%1$s on public.%1$I', t);
    execute format('drop policy if exists u_%1$s on public.%1$I', t);
    execute format('drop policy if exists d_%1$s on public.%1$I', t);
    execute format('create policy r_%1$s on public.%1$I for select to authenticated using (public.is_member())', t);
    execute format('create policy i_%1$s on public.%1$I for insert to authenticated with check (public.is_member())', t);
    execute format('create policy u_%1$s on public.%1$I for update to authenticated using (public.is_member()) with check (public.is_member())', t);
    execute format('create policy d_%1$s on public.%1$I for delete to authenticated using (public.is_editor())', t);
  end loop;
end $$;

alter table public.members enable row level security;
drop policy if exists m_read on public.members;
create policy m_read on public.members for select to authenticated using (lower(email)=lower(auth.jwt()->>'email'));

-- 4. Live updates between team members
do $$ begin
  begin alter publication supabase_realtime add table public.projects, public.issues, public.deps, public.actions, public.reports;
  exception when duplicate_object then null; end;
end $$;

-- 5. YOUR ACCOUNT: replace the email below with yours before running
insert into public.members (email, role) values ('YOUR_EMAIL@example.com','editor') on conflict (email) do update set role='editor';

-- 6. Starting data: the 11 water projects + clearly labelled sample records
insert into public.projects (id,data) values ('w-01','{"actual": 44, "agency": "WAJ", "baselineEnd": "2027-06-30", "code": "W-01", "components": [{"done": 9.5, "name": "DN1200 transmission pipeline", "qty": 18, "unit": "km"}, {"done": 0, "name": "Pumping station", "qty": 1, "unit": "no."}, {"done": 6000, "name": "Reservoir", "qty": 20000, "unit": "m³"}], "consultant": "Sample Consultant 1", "contractor": "Sample Contractor A", "critical": true, "forecastEnd": "2027-10-31", "lastReport": "2026-10", "milestones": [{"baseline": "2026-09-30", "done": false, "forecast": "2027-01-31", "name": "50% of pipeline laid"}, {"baseline": "2026-03-01", "done": true, "forecast": "2026-05-15", "name": "Pumping station site handed over"}], "name": "Transmission Abu Alanda - Tareq - Juraibeh", "notes": "Sample data to demonstrate the workflow.", "planned": 58, "readiness": {"construction": "ip", "handover": "ns", "inter": "blk", "me": "ns", "test": "ns"}, "sample": true, "sector": "water", "start": "2025-09-01", "status": "late"}'::jsonb) on conflict (id) do nothing;
insert into public.projects (id,data) values ('w-02','{"code": "W-02", "name": "Transmission Muntazah - Dabouq", "sector": "water", "status": "nd"}'::jsonb) on conflict (id) do nothing;
insert into public.projects (id,data) values ('w-03','{"actual": 38, "agency": "WAJ", "baselineEnd": "2027-12-31", "code": "W-03", "consultant": "Sample Consultant 2", "contractor": "Sample Contractor B", "forecastEnd": "2027-12-31", "name": "Transmission Abu Alanda - Zatari", "planned": 40, "readiness": {"construction": "ip", "handover": "ns", "inter": "ns", "me": "ns", "test": "ns"}, "sample": true, "sector": "water", "start": "2026-01-15", "status": "on"}'::jsonb) on conflict (id) do nothing;
insert into public.projects (id,data) values ('w-04','{"actual": 22, "agency": "YWC", "baselineEnd": "2027-09-30", "code": "W-04", "consultant": "Sample Consultant 2", "contractor": "Sample Contractor C", "forecastEnd": "2027-12-15", "name": "Transmission Zatari Connection - Hofa", "planned": 30, "readiness": {"construction": "ip", "handover": "na", "inter": "ns", "me": "ns", "test": "ns"}, "sample": true, "sector": "water", "start": "2026-03-01", "status": "risk"}'::jsonb) on conflict (id) do nothing;
insert into public.projects (id,data) values ('w-05','{"code": "W-05", "name": "New Primary System - Middle Jordan", "sector": "water", "status": "nd"}'::jsonb) on conflict (id) do nothing;
insert into public.projects (id,data) values ('w-06','{"actual": 74, "agency": "AWC", "baselineEnd": "2027-03-31", "code": "W-06", "consultant": "Sample Consultant 3", "contractor": "Sample Contractor D", "forecastEnd": "2027-02-28", "name": "Transmission - Aqaba", "planned": 70, "readiness": {"construction": "ip", "handover": "ns", "inter": "ns", "me": "ip", "test": "ns"}, "sample": true, "sector": "water", "start": "2025-06-01", "status": "ahead"}'::jsonb) on conflict (id) do nothing;
insert into public.projects (id,data) values ('w-07','{"code": "W-07", "name": "Primary System Reinforcement", "sector": "water", "status": "nd"}'::jsonb) on conflict (id) do nothing;
insert into public.projects (id,data) values ('w-08','{"code": "W-08", "name": "Transmission System - North Jordan", "sector": "water", "status": "nd"}'::jsonb) on conflict (id) do nothing;
insert into public.projects (id,data) values ('w-09','{"code": "W-09", "name": "Primary System Reinforcement - North Jordan", "sector": "water", "status": "nd"}'::jsonb) on conflict (id) do nothing;
insert into public.projects (id,data) values ('w-10','{"code": "W-10", "name": "Transmission and New Primary System - Ma''an", "sector": "water", "status": "nd"}'::jsonb) on conflict (id) do nothing;
insert into public.projects (id,data) values ('w-11','{"code": "W-11", "name": "Transmission and New Primary System - Karak and Tafileh", "sector": "water", "status": "nd"}'::jsonb) on conflict (id) do nothing;
insert into public.issues (id,data) values ('s-i1','{"action": "Coordination meeting and formal follow-up on permits", "activities": "Pipeline laying, section 4", "assoc": "Permitting authority (sample)", "causes": "Delayed approvals", "completionImpact": "About 4 months", "deadline": "2026-12-10", "delayDays": 75, "desc": "Works halted on a 3 km section pending permits.", "evidence": "Official correspondence (sample)", "follow": "Monitoring team", "hist": [{"at": 1789000000000, "by": "", "t": "Permit request resubmitted"}, {"at": 1794000000000, "by": "", "t": "First meeting held; awaiting response"}], "identified": "2026-08-10", "impact": "Pipeline alignment delayed; completion date affected", "no": "W-01-001", "owner": "Project management & employer", "priority": "c", "project": "w-01", "recovery": "Work on alternative sections in parallel", "sample": true, "status": "prog", "title": "Delay in work permits on the main road", "type": "delay"}'::jsonb) on conflict (id) do nothing;
insert into public.issues (id,data) values ('s-i2','{"action": "Define an alternative cable route", "assoc": "Electricity company (sample)", "deadline": "2027-01-15", "follow": "Consultant", "identified": "2026-10-20", "no": "W-01-002", "owner": "Contractor", "priority": "h", "project": "w-01", "sample": true, "status": "open", "title": "Clash with existing utilities near the station site", "type": "issue"}'::jsonb) on conflict (id) do nothing;
insert into public.issues (id,data) values ('s-i3','{"action": "Approve connection point drawing", "assoc": "W-03 team", "deadline": "2027-01-31", "follow": "Monitoring team", "identified": "2026-11-05", "no": "W-04-001", "owner": "Employer", "priority": "h", "project": "w-04", "sample": true, "status": "open", "title": "Awaiting confirmation of the final connection point", "type": "issue"}'::jsonb) on conflict (id) do nothing;
insert into public.actions (id,data) values ('s-a1','{"due": "2026-12-05", "issue": "s-i1", "kind": "act", "owner": "Project manager", "project": "w-01", "sample": true, "status": "open", "title": "Coordination meeting with permitting authority"}'::jsonb) on conflict (id) do nothing;
insert into public.actions (id,data) values ('s-a2','{"authority": "Steering committee (sample)", "due": "2027-01-10", "issue": "s-i1", "kind": "dec", "owner": "Monitoring team", "project": "w-01", "sample": true, "status": "open", "title": "Approve alternative route for part of the pipeline"}'::jsonb) on conflict (id) do nothing;
insert into public.actions (id,data) values ('s-a3','{"due": "2027-01-15", "issue": "s-i3", "kind": "act", "owner": "W-04 consultant", "project": "w-04", "sample": true, "status": "open", "title": "Submit connection point drawing for review"}'::jsonb) on conflict (id) do nothing;
insert into public.deps (id,data) values ('s-d1','{"deadline": "2027-03-01", "from": "w-04", "impact": "Commissioning of W-04 delayed", "req": "Physical connection — illustrative example only, not verified", "sample": true, "stakeholder": "Employer", "status": "open", "to": "w-03", "type": "phys"}'::jsonb) on conflict (id) do nothing;
insert into public.reports (id,data) values ('w-01-2026-09','{"actual": 38, "cutoff": "2026-09-25", "forecastEnd": "2027-08-31", "month": "2026-09", "planned": 46, "preparer": "Sample preparer", "project": "w-01", "reviewer": "Sample reviewer", "sample": true, "schedStatus": "risk", "snap": {"actions": [], "issues": []}, "status": "approved"}'::jsonb) on conflict (id) do nothing;
insert into public.reports (id,data) values ('w-01-2026-10','{"actual": 41, "cutoff": "2026-10-25", "forecastEnd": "2027-09-30", "month": "2026-10", "planned": 52, "preparer": "Sample preparer", "project": "w-01", "reviewer": "Sample reviewer", "sample": true, "schedStatus": "late", "snap": {"actions": [], "issues": [{"no": "W-01-001", "priority": "c", "status": "prog", "title": "Delay in work permits on the main road"}]}, "status": "approved"}'::jsonb) on conflict (id) do nothing;
insert into public.reports (id,data) values ('w-01-2026-11','{"actual": 44, "cutoff": "2026-11-25", "done": "1.2 km of pipeline laid", "forecastEnd": "2027-10-31", "month": "2026-11", "next": "Complete section 3", "ongoing": "Reservoir works", "planned": 58, "preparer": "Sample preparer", "project": "w-01", "reviewer": "Sample reviewer", "sample": true, "schedStatus": "late", "status": "review"}'::jsonb) on conflict (id) do nothing;
