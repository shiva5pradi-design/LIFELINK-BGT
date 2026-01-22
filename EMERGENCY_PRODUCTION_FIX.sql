-- ==========================================
-- EMERGENCY PRODUCTION FIX - RUN THIS NOW
-- ==========================================

-- Step 1: Fix admin_users_view with SECURITY DEFINER
DROP VIEW IF EXISTS public.admin_users_view CASCADE;

CREATE OR REPLACE VIEW public.admin_users_view 
WITH (security_invoker=false) AS
SELECT 
    p.id,
    p.name,
    au.email,
    p.phone,
    p.is_donor,
    p.is_blocked,
    p.created_at
FROM public.profiles p
LEFT JOIN auth.users au ON p.id = au.id;

ALTER VIEW public.admin_users_view OWNER TO postgres;
GRANT SELECT ON public.admin_users_view TO authenticated;

-- Step 2: Ensure requests table has contact_number column
ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS contact_number TEXT;

-- Step 3: Fix RLS on requests table
DROP POLICY IF EXISTS "Users can view approved requests" ON public.requests;
DROP POLICY IF EXISTS "Users can view own requests" ON public.requests;
DROP POLICY IF EXISTS "Users can insert requests" ON public.requests;
DROP POLICY IF EXISTS "Users can update own requests" ON public.requests;
DROP POLICY IF EXISTS "Admin can view all" ON public.requests;
DROP POLICY IF EXISTS "Admin can update all" ON public.requests;

-- Recreate policies
CREATE POLICY "Users can view approved requests" 
ON public.requests FOR SELECT 
USING (approval_status = 'approved' AND is_deleted = false);

CREATE POLICY "Users can view own requests" 
ON public.requests FOR SELECT 
USING (auth.uid() = user_id);

CREATE POLICY "Users can insert requests" 
ON public.requests FOR INSERT 
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own requests" 
ON public.requests FOR UPDATE 
USING (auth.uid() = user_id);

CREATE POLICY "Admin can view all" 
ON public.requests FOR SELECT 
TO authenticated 
USING ((SELECT email FROM auth.users WHERE id = auth.uid()) = 'shiva5pradi@gmail.com');

CREATE POLICY "Admin can update all" 
ON public.requests FOR UPDATE 
TO authenticated 
USING ((SELECT email FROM auth.users WHERE id = auth.uid()) = 'shiva5pradi@gmail.com');

-- Step 4: Grant permissions
GRANT SELECT, INSERT, UPDATE ON public.requests TO authenticated;
GRANT SELECT ON public.profiles TO authenticated;

-- Done
SELECT 'EMERGENCY FIX COMPLETE' as status;
