-- Enable UUID extension if not already enabled
create extension if not exists "uuid-ossp";

-- 1. Create PROFILES table (Linked to Auth)
create table profiles (
  id uuid references auth.users on delete cascade primary key,
  updated_at timestamp with time zone,
  name text,
  phone text unique,
  district text,
  blood_group text,
  is_donor boolean default false,
  is_available boolean default true,
  last_donated_date date,
  avatar_url text
);

-- RLS for Profiles
alter table profiles enable row level security;

create policy "Public profiles are viewable by everyone."
  on profiles for select
  using ( true );

create policy "Users can insert their own profile."
  on profiles for insert
  with check ( auth.uid() = id );

create policy "Users can update own profile."
  on profiles for update
  using ( auth.uid() = id );

-- 2. Modify REQUESTS table
-- Add user_id to link requests to users (optional, if we want them to manage it)
alter table requests add column user_id uuid references auth.users(id);
alter table requests add column district text;
alter table requests add column status text default 'active'; -- active, fulfilled, cancelled

-- RLS for Requests (Update policies)
create policy "Users can update their own requests."
  on requests for update
  using ( auth.uid() = user_id );

create policy "Users can delete their own requests."
  on requests for delete
  using ( auth.uid() = user_id );


-- 3. Create View for ACTIVE DONORS
-- Rules:
-- 1. is_donor must be TRUE
-- 2. is_available must be TRUE
-- 3. last_donated_date must be NULL OR > 60 days ago
create or replace view active_donors_view as
select *
from profiles
where 
  is_donor = true 
  and is_available = true
  and (
    last_donated_date is null 
    or last_donated_date < (current_date - interval '60 days')
  );
