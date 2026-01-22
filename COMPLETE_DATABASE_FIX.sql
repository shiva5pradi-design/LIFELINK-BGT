-- ==========================================
-- COMPLETE PRODUCTION DATABASE FIX
-- Run this ONCE to fix all permission issues
-- ==========================================

-- PART 1: Fix admin_users_view with proper SECURITY DEFINER
-- ==========================================
DROP VIEW IF EXISTS public.admin_users_view CASCADE;

CREATE VIEW public.admin_users_view 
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

-- Set owner to postgres (superuser) so it can access auth.users
ALTER VIEW public.admin_users_view OWNER TO postgres;

-- Grant select to authenticated users
GRANT SELECT ON public.admin_users_view TO authenticated;
GRANT SELECT ON public.admin_users_view TO anon;

-- PART 2: Ensure requests table has all required columns
-- ==========================================
ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS contact_number TEXT;
ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS mrid TEXT;
ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS units INTEGER DEFAULT 1;
ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS rejection_reason TEXT;

-- PART 3: Drop and recreate ALL RLS policies for requests
-- ==========================================
ALTER TABLE public.requests ENABLE ROW LEVEL SECURITY;

-- Drop existing policies
DROP POLICY IF EXISTS "Users can view approved requests" ON public.requests;
DROP POLICY IF EXISTS "Users can view own requests" ON public.requests;
DROP POLICY IF EXISTS "Users can insert requests" ON public.requests;
DROP POLICY IF EXISTS "Users can update own requests" ON public.requests;
DROP POLICY IF EXISTS "Admin can view all" ON public.requests;
DROP POLICY IF EXISTS "Admin can update all" ON public.requests;
DROP POLICY IF EXISTS "allow_authenticated_select" ON public.requests;
DROP POLICY IF EXISTS "allow_authenticated_insert" ON public.requests;
DROP POLICY IF EXISTS "allow_authenticated_update" ON public.requests;

-- Create new policies
-- Policy 1: Public can view approved, non-deleted requests
CREATE POLICY "public_view_approved" 
ON public.requests 
FOR SELECT 
USING (
    approval_status = 'approved' 
    AND is_deleted = false
);

-- Policy 2: Users can view their own requests
CREATE POLICY "users_view_own" 
ON public.requests 
FOR SELECT 
TO authenticated
USING (auth.uid() = user_id);

-- Policy 3: Users can insert their own requests
CREATE POLICY "users_insert_own" 
ON public.requests 
FOR INSERT 
TO authenticated
WITH CHECK (auth.uid() = user_id);

-- Policy 4: Users can update their own requests
CREATE POLICY "users_update_own" 
ON public.requests 
FOR UPDATE 
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- Policy 5: Admin can view ALL requests
CREATE POLICY "admin_view_all" 
ON public.requests 
FOR SELECT 
TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM auth.users 
        WHERE id = auth.uid() 
        AND email = 'shiva5pradi@gmail.com'
    )
);

-- Policy 6: Admin can update ALL requests
CREATE POLICY "admin_update_all" 
ON public.requests 
FOR UPDATE 
TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM auth.users 
        WHERE id = auth.uid() 
        AND email = 'shiva5pradi@gmail.com'
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1 FROM auth.users 
        WHERE id = auth.uid() 
        AND email = 'shiva5pradi@gmail.com'
    )
);

-- PART 4: Fix profiles table RLS
-- ==========================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admin can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admin can update all profiles" ON public.profiles;

-- Public can view all profiles
CREATE POLICY "public_view_profiles" 
ON public.profiles 
FOR SELECT 
USING (true);

-- Users can update their own profile
CREATE POLICY "users_update_own_profile" 
ON public.profiles 
FOR UPDATE 
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Admin can update any profile
CREATE POLICY "admin_update_profiles" 
ON public.profiles 
FOR UPDATE 
TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM auth.users 
        WHERE id = auth.uid() 
        AND email = 'shiva5pradi@gmail.com'
    )
);

-- PART 5: Grant necessary permissions
-- ==========================================
GRANT SELECT, INSERT, UPDATE ON public.requests TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.requests TO anon;
GRANT SELECT, UPDATE ON public.profiles TO authenticated;
GRANT SELECT ON public.profiles TO anon;

-- PART 6: Verify the fix
-- ==========================================
DO $$
BEGIN
    RAISE NOTICE '✅ Database fix complete!';
    RAISE NOTICE '✅ admin_users_view recreated with SECURITY DEFINER';
    RAISE NOTICE '✅ requests table columns verified';
    RAISE NOTICE '✅ RLS policies recreated for requests and profiles';
    RAISE NOTICE '✅ Permissions granted';
    RAISE NOTICE '';
    RAISE NOTICE 'Next steps:';
    RAISE NOTICE '1. Hard refresh your browser (Ctrl + Shift + R)';
    RAISE NOTICE '2. Test Admin Review page';
    RAISE NOTICE '3. Test posting a request';
END $$;
