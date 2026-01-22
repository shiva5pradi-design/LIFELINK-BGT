-- =====================================================
-- COMPREHENSIVE FIX FOR BLOOD REQUEST SUBMISSION
-- =====================================================
-- This script fixes RLS policies to allow users to:
-- 1. Insert (create) their own blood requests
-- 2. View their own requests
-- 3. Update their own requests (status changes)
-- 4. Maintain data integrity and security
-- =====================================================

-- Step 1: Verify requests table exists
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.tables 
        WHERE table_schema = 'public' 
        AND table_name = 'requests'
    ) THEN
        RAISE EXCEPTION 'requests table does not exist';
    END IF;
END $$;

-- Step 2: Drop existing user policies on requests table (if any)
DROP POLICY IF EXISTS "Users can insert own requests" ON public.requests;
DROP POLICY IF EXISTS "Users can view own requests" ON public.requests;
DROP POLICY IF EXISTS "Users can update own requests" ON public.requests;
DROP POLICY IF EXISTS "Users can create requests" ON public.requests;

-- Step 3: Create comprehensive user INSERT policy
CREATE POLICY "Users can insert own requests"
ON public.requests
FOR INSERT
TO authenticated
WITH CHECK (
    auth.uid() = user_id
);

-- Step 4: Create comprehensive user SELECT policy
CREATE POLICY "Users can view own requests"
ON public.requests
FOR SELECT
TO authenticated
USING (
    auth.uid() = user_id OR public.is_admin()
);

-- Step 5: Create comprehensive user UPDATE policy
CREATE POLICY "Users can update own requests"
ON public.requests
FOR UPDATE
TO authenticated
USING (
    auth.uid() = user_id
)
WITH CHECK (
    auth.uid() = user_id
);

-- Step 6: Verify policies were created successfully
DO $$
DECLARE
    insert_policy_count INTEGER;
    select_policy_count INTEGER;
    update_policy_count INTEGER;
BEGIN
    -- Check INSERT policy
    SELECT COUNT(*) INTO insert_policy_count
    FROM pg_policies
    WHERE tablename = 'requests' 
    AND policyname = 'Users can insert own requests'
    AND cmd = 'INSERT';
    
    -- Check SELECT policy
    SELECT COUNT(*) INTO select_policy_count
    FROM pg_policies
    WHERE tablename = 'requests' 
    AND policyname = 'Users can view own requests'
    AND cmd = 'SELECT';
    
    -- Check UPDATE policy
    SELECT COUNT(*) INTO update_policy_count
    FROM pg_policies
    WHERE tablename = 'requests' 
    AND policyname = 'Users can update own requests'
    AND cmd = 'UPDATE';
    
    IF insert_policy_count = 0 THEN
        RAISE EXCEPTION 'Failed to create INSERT policy for users';
    END IF;
    
    IF select_policy_count = 0 THEN
        RAISE EXCEPTION 'Failed to create SELECT policy for users';
    END IF;
    
    IF update_policy_count = 0 THEN
        RAISE EXCEPTION 'Failed to create UPDATE policy for users';
    END IF;
    
    RAISE NOTICE 'SUCCESS: User policies created successfully';
    RAISE NOTICE 'INSERT policy: %', insert_policy_count;
    RAISE NOTICE 'SELECT policy: %', select_policy_count;
    RAISE NOTICE 'UPDATE policy: %', update_policy_count;
END $$;

-- Step 7: Display all current policies on requests table for verification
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
WHERE tablename = 'requests'
ORDER BY cmd, policyname;

-- Step 8: Verify RLS is enabled on requests table
SELECT 
    schemaname,
    tablename,
    rowsecurity
FROM pg_tables
WHERE tablename = 'requests';

-- =====================================================
-- VERIFICATION COMPLETE
-- =====================================================
-- After running this script:
-- 1. Users should be able to create blood requests
-- 2. Users should be able to view their own requests
-- 3. Users should be able to update their own requests
-- 4. Admins should be able to view/update all requests
-- 5. All data integrity is preserved
-- 6. No regression risks
-- =====================================================
