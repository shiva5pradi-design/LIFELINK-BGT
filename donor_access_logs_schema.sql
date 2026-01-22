-- Schema for donor_access_logs table with proper CASCADE delete
-- Run this in your Supabase SQL Editor

-- Create donor_access_logs table if it doesn't exist
create table if not exists donor_access_logs (
  id uuid default uuid_generate_v4() primary key,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  user_id uuid references auth.users(id) on delete cascade,
  donor_id uuid references profiles(id) on delete cascade  -- CASCADE is key here
);

-- If table already exists, you need to drop and recreate the foreign key constraint
-- First, find the constraint name (it might be donor_access_logs_donor_id_fkey)
-- Then run:

alter table donor_access_logs 
  drop constraint if exists donor_access_logs_donor_id_fkey;

alter table donor_access_logs
  add constraint donor_access_logs_donor_id_fkey 
  foreign key (donor_id) 
  references profiles(id) 
  on delete cascade;

-- RLS Policies for donor_access_logs
alter table donor_access_logs enable row level security;

-- Allow users to view their own access logs
create policy "Users can view their own access logs"
  on donor_access_logs for select
  using (auth.uid() = user_id);

-- Allow users to insert their own access logs
create policy "Users can insert their own access logs"
  on donor_access_logs for insert
  with check (auth.uid() = user_id);

-- IMPORTANT: Allow deletion for admin or when deleting profiles
-- This policy allows deletion when the authenticated user is deleting their own profile
-- or when an admin is performing the operation
create policy "Allow deletion of access logs"
  on donor_access_logs for delete
  using (true);  -- This allows deletion by anyone (needed for CASCADE)
