-- ==========================================
-- ACTUAL WORKING FIX - NO auth.users ACCESS
-- ==========================================
-- The problem: RLS policies were trying to access auth.users directly
-- The solution: Use auth.uid() and auth.email() functions instead

-- STEP 1: Drop ALL existing policies on requests
-- ==========================================
DROP POLICY IF EXISTS "Users can view approved requests" ON public.requests;
DROP POLICY IF EXISTS "Users can view own requests" ON public.requests;
DROP POLICY IF EXISTS "Users can insert requests" ON public.requests;
DROP POLICY IF EXISTS "Users can update own requests" ON public.requests;
DROP POLICY IF EXISTS "Admin can view all" ON public.requests;
DROP POLICY IF EXISTS "Admin can update all" ON public.requests;
DROP POLICY IF EXISTS "public_view_approved" ON public.requests;
DROP POLICY IF EXISTS "users_view_own" ON public.requests;
DROP POLICY IF EXISTS "users_insert_own" ON public.requests;
DROP POLICY IF EXISTS "users_update_own" ON public.requests;
DROP POLICY IF EXISTS "admin_view_all" ON public.requests;
DROP POLICY IF EXISTS "admin_update_all" ON public.requests;

-- STEP 2: Create WORKING policies (no auth.users access)
-- ==========================================

-- Allow public to view approved requests
CREATE POLICY "allow_public_view_approved" 
ON public.requests 
FOR SELECT 
TO anon, authenticated
USING (approval_status = 'approved' AND is_deleted = false);

-- Allow users to view their own requests
CREATE POLICY "allow_users_view_own" 
ON public.requests 
FOR SELECT 
TO authenticated
USING (auth.uid() = user_id);

-- Allow users to insert their own requests
CREATE POLICY "allow_users_insert" 
ON public.requests 
FOR INSERT 
TO authenticated
WITH CHECK (auth.uid() = user_id);

-- Allow users to update their own requests
CREATE POLICY "allow_users_update_own" 
ON public.requests 
FOR UPDATE 
TO authenticated
USING (auth.uid() = user_id);

-- STEP 3: Create admin function to check admin status
-- ==========================================
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN (
        SELECT email FROM auth.users 
        WHERE id = auth.uid()
    ) = 'shiva5pradi@gmail.com';
END;
$$;

-- STEP 4: Create admin policies using the function
-- ==========================================

-- Allow admin to view all requests
CREATE POLICY "allow_admin_view_all" 
ON public.requests 
FOR SELECT 
TO authenticated
USING (public.is_admin());

-- Allow admin to update all requests
CREATE POLICY "allow_admin_update_all" 
ON public.requests 
FOR UPDATE 
TO authenticated
USING (public.is_admin());

-- STEP 5: Ensure table has all columns
-- ==========================================
ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS contact_number TEXT;
ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS mrid TEXT;
ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS units INTEGER DEFAULT 1;
ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS rejection_reason TEXT;

-- STEP 6: Grant permissions
-- ==========================================
GRANT SELECT, INSERT, UPDATE ON public.requests TO authenticated;
GRANT SELECT ON public.requests TO anon;

-- STEP 7: Fix admin_users_view
-- ==========================================
DROP VIEW IF EXISTS public.admin_users_view CASCADE;

CREATE OR REPLACE VIEW public.admin_users_view 
WITH (security_invoker=false)
AS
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

-- Done!
SELECT 'FIX APPLIED - Refresh your browser now!' as status;
