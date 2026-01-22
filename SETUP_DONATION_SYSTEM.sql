-- 1. Create the donation_submissions table
create table if not exists public.donation_submissions (
  id uuid default gen_random_uuid() primary key,
  donor_id uuid references auth.users(id) not null,
  
  -- Donation Details
  donation_date date not null,
  blood_bank_name text not null,
  blood_bank_location text not null,
  units_donated integer default 1,
  donation_type text check (donation_type in ('Whole Blood', 'Platelets', 'Plasma')),
  
  -- Proof Documents (Storage paths)
  certificate_image_path text, 
  donation_photo_path text,
  additional_notes text,
  
  -- Verification
  status text default 'pending' check (status in ('pending', 'approved', 'rejected')),
  admin_id uuid references auth.users(id),
  admin_notes text,
  reviewed_at timestamp with time zone,
  
  -- Certificate Details
  certificate_number text unique,
  certificate_generated_at timestamp with time zone,
  certificate_url text, -- Link to the PDF
  
  created_at timestamp with time zone default now(),
  updated_at timestamp with time zone default now()
);

-- 2. Update profiles table to track stats
alter table public.profiles 
add column if not exists verified_donations_count integer default 0,
add column if not exists last_verified_donation_date date,
add column if not exists is_verified_donor boolean default false;

-- 3. Enable RLS
alter table public.donation_submissions enable row level security;

-- 4. RLS Policies

-- Donors can view their own submissions
create policy "Donors can view own submissions"
  on public.donation_submissions for select
  using (auth.uid() = donor_id);

-- Donors can insert their own submissions
create policy "Donors can create submissions"
  on public.donation_submissions for insert
  with check (auth.uid() = donor_id);

-- Admins can view all submissions (assuming 'is_admin' column exists in profiles or logic matches existing admin check)
-- Note: Adjust the admin check logic to match your application's specific admin role implementation
create policy "Admins can view all submissions"
  on public.donation_submissions for select
  using (
    exists (
      select 1 from public.profiles
      where profiles.id = auth.uid() and profiles.is_admin = true
    )
  );

-- Admins can update submissions (approve/reject)
create policy "Admins can update submissions"
  on public.donation_submissions for update
  using (
    exists (
      select 1 from public.profiles
      where profiles.id = auth.uid() and profiles.is_admin = true
    )
  );

-- 5. Storage Bucket Setup (donation-proofs)
-- Attempt to insert bucket if not exists (Standard Supabase Storage)
insert into storage.buckets (id, name, public)
values ('donation-proofs', 'donation-proofs', false)
on conflict (id) do nothing;

-- 6. Storage Policies

-- Authenticated users can upload to donation-proofs
create policy "Authenticated users can upload proofs"
  on storage.objects for insert
  with check (
    bucket_id = 'donation-proofs' 
    and auth.role() = 'authenticated'
  );

-- Users can view their own uploaded files (or admins can view all)
create policy "Users can view own proofs"
  on storage.objects for select
  using (
    bucket_id = 'donation-proofs'
    and (
      auth.uid() = owner -- The user who uploaded it
      or 
      exists (
        select 1 from public.profiles
        where profiles.id = auth.uid() and profiles.is_admin = true
      )
    )
  );
