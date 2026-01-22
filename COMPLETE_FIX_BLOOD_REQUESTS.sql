-- =====================================================
-- COMPLETE FIX FOR BLOOD REQUEST SUBMISSION
-- =====================================================
-- This adds both INSERT and SELECT RLS policies
-- to allow users to create and view their own requests
-- =====================================================

-- Step 1: Drop existing policies if they exist (idempotent)
DROP POLICY IF EXISTS "Users can insert own requests" ON public.requests;
DROP POLICY IF EXISTS "Users can view own requests" ON public.requests;

-- Step 2: Create INSERT policy
-- Allows users to create requests where user_id matches their auth ID
CREATE POLICY "Users can insert own requests"
ON public.requests
FOR INSERT
TO authenticated
WITH CHECK (
    auth.uid() = user_id
);

-- Step 3: Create SELECT policy
-- Allows users to view their own requests (needed for .select() to work)
CREATE POLICY "Users can view own requests"
ON public.requests
FOR SELECT
TO authenticated
USING (
    auth.uid() = user_id OR public.is_admin()
);

-- Step 4: Verify policies were created
SELECT 
    policyname,
    cmd,
    CASE 
        WHEN cmd = 'INSERT' THEN 'Allows creating own requests'
        WHEN cmd = 'SELECT' THEN 'Allows viewing own requests + admin access'
        ELSE 'Other'
    END as description
FROM pg_policies
WHERE tablename = 'requests' 
AND policyname IN ('Users can insert own requests', 'Users can view own requests')
ORDER BY cmd;

-- Expected output:
-- Users can insert own requests | INSERT | Allows creating own requests
-- Users can view own requests   | SELECT | Allows viewing own requests + admin access
