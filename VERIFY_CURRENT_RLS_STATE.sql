-- =====================================================
-- VERIFICATION SCRIPT - CHECK EXISTING RLS POLICIES
-- =====================================================
-- Run this BEFORE applying the fix to understand current state
-- =====================================================

-- 1. Check if RLS is enabled on requests table
SELECT 
    schemaname,
    tablename,
    rowsecurity as "RLS Enabled"
FROM pg_tables
WHERE tablename = 'requests';

-- 2. List ALL current policies on requests table
SELECT 
    policyname as "Policy Name",
    cmd as "Command",
    roles as "Roles",
    CASE 
        WHEN qual IS NOT NULL THEN 'Has USING clause'
        ELSE 'No USING clause'
    END as "USING",
    CASE 
        WHEN with_check IS NOT NULL THEN 'Has WITH CHECK clause'
        ELSE 'No WITH CHECK clause'
    END as "WITH CHECK"
FROM pg_policies
WHERE tablename = 'requests'
ORDER BY cmd, policyname;

-- 3. Check specifically for INSERT policy
SELECT 
    COUNT(*) as "INSERT Policy Count",
    STRING_AGG(policyname, ', ') as "INSERT Policy Names"
FROM pg_policies
WHERE tablename = 'requests' 
AND cmd = 'INSERT';

-- 4. Check if user can insert (test query - will fail if no policy)
-- This is just to show what the error would be
-- COMMENT THIS OUT if you don't want to test
-- INSERT INTO requests (patient_name, user_id) VALUES ('TEST', auth.uid());
