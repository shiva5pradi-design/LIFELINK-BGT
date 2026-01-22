-- =======================================================
-- DEFINITIVE FIX FOR "PERMISSION DENIED FOR TABLE USERS"
-- =======================================================
-- Reason for error: RLS Policies directly accessing 'auth.users' table.
-- Solution: Use a SECURITY DEFINER function to bypass the restriction safely.

-- 1. DROP EVERYTHING related to profiles RLS to ensure a clean slate
--    (Dropping policies will fail if they don't exist, so we use IF EXISTS)
DO $$
DECLARE
    pol record;
BEGIN
    FOR pol IN SELECT policyname FROM pg_policies WHERE tablename = 'profiles'
    LOOP
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.profiles', pol.policyname);
    END LOOP;
END $$;

-- 2. CREATE SECURE CHECK FUNCTION
--    Must be SECURITY DEFINER to read auth.users
DROP FUNCTION IF EXISTS public.is_admin() CASCADE;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 
        FROM auth.users 
        WHERE id = auth.uid() 
        AND email = 'shiva5pradi@gmail.com'
    );
END;
$$;

-- 3. ENABLE RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 4. CREATE NEW POLICIES (No direct auth.users access)

-- Public View
CREATE POLICY "allow_public_select" ON public.profiles
FOR SELECT USING (true);

-- User Insert (Self)
CREATE POLICY "allow_user_insert" ON public.profiles
FOR INSERT TO authenticated
WITH CHECK (auth.uid() = id);

-- User Update (Self)
CREATE POLICY "allow_user_update" ON public.profiles
FOR UPDATE TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Admin Update (Using Secure Function)
CREATE POLICY "allow_admin_update" ON public.profiles
FOR UPDATE TO authenticated
USING (public.is_admin());

-- 5. REFRESH PERMISSIONS
GRANT SELECT ON public.profiles TO anon;
GRANT SELECT, INSERT, UPDATE ON public.profiles TO authenticated;

SELECT '✅ SUCCESS: Profile permissions fixed. No more access errors.' as status;
