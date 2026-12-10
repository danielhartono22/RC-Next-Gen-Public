-- ==========================================================================================
-- Memulihkan digit Customer Master dari ListCust.csv
-- ==========================================================================================
-- Kelanjutan dari 20260928010000, yang memperbaiki claim. Tabel public.customers - yang mengisi
-- modul Key Master -> Customer Master - mengalami kerusakan impor yang sama:
--
--   175 KTP, 5 NPWP dan 17 nomor rekening tersimpan sebagai 1.10304E+15
--
-- Sumbernya, data-rc/ListCust.csv, memuat 1266 KTP dan 110 NPWP tanpa satu pun bentuk eksponen.
-- Kuncinya kolom Payer, yang sama dengan public.customers.customer_code.
--
-- Selain memperbaiki angka yang rusak, berkas ini juga MENGISI kolom yang masih kosong dari
-- sumber yang sama - termasuk Contact Person, kolom baru yang diminta pemilik dan belum pernah
-- terisi. Nilai yang sudah benar tidak pernah ditimpa, dan tidak ada baris yang ditambah
-- maupun dihapus.
--
-- Aman dijalankan berulang.
-- ==========================================================================================

drop table if exists rc_sumber_cust;
create temporary table rc_sumber_cust(
  customer_code text primary key, ktp text, npwp text, no_rek text, nama_rek text,
  bank text, top_text text, contact_person text
) on commit drop;

-- [VERSI PUBLIK] Baris data asli (KTP/NPWP/rekening customer) dihapus. Isi tabel ini dari file sumber lokal yang tidak di-commit (data-rc/Compile.csv).
insert into rc_sumber_cust values
 ('CONTOH-0001','','','','','','','');

create or replace temporary view rc_pola_cust as select '^[0-9]+([.][0-9]+)?[Ee][+-]?[0-9]+$' as p;

update public.customers c
   set ktp            = case when nullif(x.ktp,'') is not null
                              and (coalesce(c.ktp,'')='' or c.ktp ~ (select p from rc_pola_cust))
                             then x.ktp else c.ktp end,
       npwp           = case when nullif(x.npwp,'') is not null
                              and (coalesce(c.npwp,'')='' or c.npwp ~ (select p from rc_pola_cust))
                             then x.npwp else c.npwp end,
       account_number = case when nullif(x.no_rek,'') is not null
                              and (coalesce(c.account_number,'')='' or c.account_number ~ (select p from rc_pola_cust))
                             then x.no_rek else c.account_number end,
       account_name   = case when nullif(x.nama_rek,'') is not null and coalesce(c.account_name,'')=''
                             then x.nama_rek else c.account_name end,
       bank           = case when nullif(x.bank,'') is not null and coalesce(c.bank,'')=''
                             then x.bank else c.bank end,
       top_text       = case when nullif(x.top_text,'') is not null
                              and (coalesce(c.top_text,'')='' or c.top_text ~ (select p from rc_pola_cust))
                             then x.top_text else c.top_text end,
       contact_person = case when nullif(x.contact_person,'') is not null and coalesce(c.contact_person,'')=''
                             then x.contact_person else c.contact_person end,
       updated_at     = now()
  from rc_sumber_cust x
 where c.customer_code = x.customer_code;

create or replace function rc_private.marker_20260929() returns boolean
language sql immutable set search_path='' as $$select true$$;
revoke all on function rc_private.marker_20260929() from public,anon;
grant execute on function rc_private.marker_20260929() to authenticated;

select 'Customer Master dipulihkan' as hasil,
 (select count(*) from public.customers where ktp ~ (select p from rc_pola_cust)) as ktp_masih_eksponen,
 (select count(*) from public.customers where npwp ~ (select p from rc_pola_cust)) as npwp_masih_eksponen,
 (select count(*) from public.customers where account_number ~ (select p from rc_pola_cust)) as rekening_masih_eksponen,
 (select count(*) from public.customers where coalesce(btrim(ktp),'')<>'') as customer_ber_ktp,
 (select count(*) from public.customers where coalesce(btrim(contact_person),'')<>'') as ber_contact_person,
 (select count(*) from public.customers) as total_customer;
