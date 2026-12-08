insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('pedaltrack-photos', 'pedaltrack-photos', true, 5242880, array['image/jpeg', 'image/png'])
on conflict (id) do nothing;
