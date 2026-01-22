-- Check what's causing the "permission denied for table users" error
-- This will show us any triggers or functions that might be the problem

-- 1. Check for triggers on requests table
SELECT 
    trigger_name,
    event_manipulation,
    action_statement
FROM information_schema.triggers
WHERE event_object_table = 'requests';

-- 2. Check for functions that reference auth.users
SELECT 
    routine_name,
    routine_definition
FROM information_schema.routines
WHERE routine_schema = 'public'
AND routine_definition LIKE '%auth.users%';

-- 3. Check current RLS policies on requests
SELECT 
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual,
    with_check
FROM pg_policies
WHERE tablename = 'requests';
