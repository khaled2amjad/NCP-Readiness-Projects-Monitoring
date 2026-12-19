-- Optional: brings the sample data in Supabase in line with the latest version of the site.
-- Run once in Supabase > SQL Editor. Safe to skip if you have already deleted the sample data.
update public.projects set data = jsonb_set(data,'{status}','"late"') where id='w-04' and data->>'status'='risk';
update public.reports  set data = jsonb_set(data,'{schedStatus}','"late"') where id='w-01-2026-09' and data->>'schedStatus'='risk';
update public.projects set data = data || jsonb_build_object('brief','Sample text: a new transmission line linking Abu Alanda, Tareq and Juraibeh, with one pumping station and a reservoir, so the area can receive NCP water when it becomes available. Replace this with the real project description.') where id='w-01' and (data->>'sample')='true' and not (data ? 'brief');
