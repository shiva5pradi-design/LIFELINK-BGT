-- =====================================================
-- MINIMAL FIX FOR BLOOD REQUEST SUBMISSION
-- =====================================================
-- SCOPE: Only adds missing INSERT policy for users
-- IMPACT: Allows authenticated users to create blood requests
-- RISK: NONE - Only adds permission, no schema/data changes
-- =====================================================

-- Drop policy if it exists (idempotent)
DROP POLICY IF EXISTS "Users can insert own requests" ON public.requests;

-- Add INSERT policy for authenticated users
-- This allows users to create requests where user_id matches their auth ID
CREATE POLICY "Users can insert own requests"
ON public.requests
FOR INSERT
TO authenticated
WITH CHECK (
    auth.uid() = user_id
);

-- Verify policy was created
SELECT 
    policyname,
    cmd,
    qual,
    with_check
FROM pg_policies
WHERE tablename = 'requests' 
AND policyname = 'Users can insert own requests';
