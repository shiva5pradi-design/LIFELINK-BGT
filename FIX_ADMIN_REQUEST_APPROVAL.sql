-- =====================================================
-- COMPREHENSIVE FIX FOR ADMIN BLOOD REQUEST APPROVAL/REJECTION
-- =====================================================
-- This script fixes RLS policies to allow admins to:
-- 1. View all blood requests
-- 2. Update (approve/reject) blood requests
-- 3. Maintain data integrity and security
-- =====================================================

-- Step 1: Verify is_admin() function exists and works correctly
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_proc 
        WHERE proname = 'is_admin' 
        AND pronamespace = 'public'::regnamespace
    ) THEN
        RAISE EXCEPTION 'is_admin() function does not exist. Please run SECURITY_HARDENING_V3.sql first.';
    END IF;
END $$;

-- Step 2: Drop existing admin policies on requests table (if any)
DROP POLICY IF EXISTS "Admins can view all requests" ON public.requests;
DROP POLICY IF EXISTS "Admins can update requests" ON public.requests;
DROP POLICY IF EXISTS "Admin full access to requests" ON public.requests;

-- Step 3: Create comprehensive admin SELECT policy
CREATE POLICY "Admins can view all requests"
ON public.requests
FOR SELECT
TO authenticated
USING (
    public.is_admin()
);

-- Step 4: Create comprehensive admin UPDATE policy
CREATE POLICY "Admins can update requests"
ON public.requests
FOR UPDATE
TO authenticated
USING (
    public.is_admin()
)
WITH CHECK (
    public.is_admin()
);

-- Step 5: Verify policies were created successfully
DO $$
DECLARE
    select_policy_count INTEGER;
    update_policy_count INTEGER;
BEGIN
    -- Check SELECT policy
    SELECT COUNT(*) INTO select_policy_count
    FROM pg_policies
    WHERE tablename = 'requests' 
    AND policyname = 'Admins can view all requests'
    AND cmd = 'SELECT';
    
    -- Check UPDATE policy
    SELECT COUNT(*) INTO update_policy_count
    FROM pg_policies
    WHERE tablename = 'requests' 
    AND policyname = 'Admins can update requests'
    AND cmd = 'UPDATE';
    
    IF select_policy_count = 0 THEN
        RAISE EXCEPTION 'Failed to create SELECT policy for admins';
    END IF;
    
    IF update_policy_count = 0 THEN
        RAISE EXCEPTION 'Failed to create UPDATE policy for admins';
    END IF;
    
    RAISE NOTICE 'SUCCESS: Admin policies created successfully';
    RAISE NOTICE 'SELECT policy: %', select_policy_count;
    RAISE NOTICE 'UPDATE policy: %', update_policy_count;
END $$;

-- Step 6: Display all current policies on requests table for verification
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

-- Step 7: Test admin access (this will show if current user is admin)
SELECT 
    CASE 
        WHEN public.is_admin() THEN 'ADMIN ACCESS CONFIRMED'
        ELSE 'NOT AN ADMIN USER'
    END as admin_status;

-- =====================================================
-- VERIFICATION COMPLETE
-- =====================================================
-- After running this script:
-- 1. Admins should be able to view all requests
-- 2. Admins should be able to approve/reject requests
-- 3. All data integrity is preserved
-- 4. No regression risks
-- =====================================================
