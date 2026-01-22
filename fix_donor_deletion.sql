-- Fix for donor deletion issue
-- Run this in your Supabase SQL Editor

-- Add a DELETE policy for donor_access_logs that allows admins to delete
-- This will allow the admin to delete access logs before deleting the profile

create policy "Admins can delete any access logs"
  on donor_access_logs for delete
  using (
    auth.uid() IN (
      SELECT id FROM auth.users WHERE email = 'shiva5pradi@gmail.com'
    )
  );

-- Alternatively, if you want to use CASCADE delete (cleaner approach):
-- This will automatically delete access logs when a profile is deleted

-- First, drop the existing foreign key constraint
alter table donor_access_logs 
  drop constraint if exists donor_access_logs_donor_id_fkey;

-- Recreate it with CASCADE delete
alter table donor_access_logs
  add constraint donor_access_logs_donor_id_fkey 
  foreign key (donor_id) 
  references profiles(id) 
  on delete cascade;
