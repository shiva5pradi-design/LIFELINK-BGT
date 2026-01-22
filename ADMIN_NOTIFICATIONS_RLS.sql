-- Add RLS policy to allow admins to view all requests for notifications
-- This is needed for the AdminNotifications component

-- First, check if the policy already exists and drop it if it does
DROP POLICY IF EXISTS "Admins can view all requests" ON public.requests;

-- Create policy to allow admins to view all requests
CREATE POLICY "Admins can view all requests"
ON public.requests
FOR SELECT
TO authenticated
USING (
    public.is_admin()
);

-- Verify the policy was created
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual
FROM pg_policies
WHERE tablename = 'requests' AND policyname = 'Admins can view all requests';
