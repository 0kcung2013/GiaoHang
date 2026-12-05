begin;

alter table private.manual_backup_jobs
  add column archive_key text check (
    archive_key is null or (status = 'completed' and archive_key like 'postgresql/%')
  );

-- Older completed rows describe local Windows or Docker archives.
-- For R2 rows, bytes and SHA-256 refer to the encrypted object.
comment on column private.manual_backup_jobs.archive_key is
  'Private R2 object key. NULL identifies a local archive or an unfinished job.';

commit;
