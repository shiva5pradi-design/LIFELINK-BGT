-- =================================================================
-- PRODUCTION DEPLOYMENT SCRIPT (SAFE MODE)
-- =================================================================
-- GOAL: Fix permissions, Ensure Schema Integrity, Protect Data.
-- SAFEGUARDS: Uses 'IF NOT EXISTS' for tables/columns. 
--             Replaces Policies/Views (No data loss).
-- =================================================================

-- 1. SECURE ADMIN FUNCTION (Critical for RLS)
--------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    -- Checks if the user's email matches the admin list
    -- Modify this list if you have other admins
    RETURN EXISTS (
        SELECT 1 
        FROM auth.users 
        WHERE id = auth.uid() 
        AND email IN ('shiva5pradi@gmail.com', 'lifelinkbgt@gmail.com', 'subash25032003@gmail.com')
    );
END;
$$;

-- 2. TABLE INTEGRITY CHECKS (Add missing columns only)
--------------------------------------------------------------------
-- Ensure 'profiles' has all columns
DO $$
BEGIN
    -- Add columns if they don't exist (Idempotent)
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='profiles' AND column_name='is_blocked') THEN
        ALTER TABLE public.profiles ADD COLUMN is_blocked BOOLEAN DEFAULT false;
    END IF;
END $$;

-- Ensure 'requests' has all columns
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='requests' AND column_name='contact_number') THEN
        ALTER TABLE public.requests ADD COLUMN contact_number TEXT;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='requests' AND column_name='rejection_reason') THEN
        ALTER TABLE public.requests ADD COLUMN rejection_reason TEXT;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='requests' AND column_name='units') THEN
        ALTER TABLE public.requests ADD COLUMN units INTEGER DEFAULT 1;
    END IF;
END $$;

-- 3. FIX PROFILES RLS (Definitive Permission Fix)
--------------------------------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Dynamic Policy Cleanup (Safe: Policies don't hold data)
DO $$
DECLARE pol record;
BEGIN
    FOR pol IN SELECT policyname FROM pg_policies WHERE tablename = 'profiles' LOOP
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.profiles', pol.policyname);
    END LOOP;
END $$;

-- Re-apply Correct Policies
CREATE POLICY "public_view_profiles" ON public.profiles FOR SELECT USING (true);

CREATE POLICY "users_insert_own_profile" ON public.profiles FOR INSERT TO authenticated 
WITH CHECK (auth.uid() = id);

CREATE POLICY "users_update_own_profile" ON public.profiles FOR UPDATE TO authenticated 
USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

CREATE POLICY "admin_all_access_profiles" ON public.profiles FOR ALL TO authenticated 
USING (public.is_admin());

-- 4. FIX REQUESTS RLS
--------------------------------------------------------------------
ALTER TABLE public.requests ENABLE ROW LEVEL SECURITY;

-- Dynamic Policy Cleanup for Requests
DO $$
DECLARE pol record;
BEGIN
    FOR pol IN SELECT policyname FROM pg_policies WHERE tablename = 'requests' LOOP
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.requests', pol.policyname);
    END LOOP;
END $$;

-- Re-apply Correct Policies
CREATE POLICY "public_view_requests" ON public.requests FOR SELECT USING (true);

CREATE POLICY "users_insert_requests" ON public.requests FOR INSERT TO authenticated 
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "users_update_own_requests" ON public.requests FOR UPDATE TO authenticated 
USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "users_delete_own_requests" ON public.requests FOR DELETE TO authenticated 
USING (auth.uid() = user_id);

CREATE POLICY "admin_all_access_requests" ON public.requests FOR ALL TO authenticated 
USING (public.is_admin());

-- 5. ADMIN USERS VIEW (Security Definer for Email Access)
--------------------------------------------------------------------
CREATE OR REPLACE VIEW public.admin_users_view AS
SELECT 
    p.id,
    p.name,
    au.email, -- Securely accessed via join if permissions allow
    p.phone,
    p.is_donor,
    p.is_blocked,
    p.created_at
FROM public.profiles p
JOIN auth.users au ON p.id = au.id;

-- Grant access to the view (But RLS on tables will still apply, so we need a secure function for admins)
-- Actually, a better approach for Admin Dashboard is a Function to avoid RLS on auth.users entirely.

CREATE OR REPLACE FUNCTION get_all_users_admin()
RETURNS TABLE (
    id uuid,
    name text,
    email text,
    phone text,
    is_donor boolean,
    is_blocked boolean,
    created_at timestamptz
) 
LANGUAGE plpgsql
SECURITY DEFINER -- Critical: Bypasses RLS
SET search_path = public
AS $$
BEGIN
    -- Security Check: Only allow if caller is admin
    IF NOT EXISTS (
        SELECT 1 FROM auth.users WHERE id = auth.uid() 
        AND email IN ('shiva5pradi@gmail.com', 'lifelinkbgt@gmail.com', 'subash25032003@gmail.com')
    ) THEN
        RAISE EXCEPTION 'Access Denied: Admins Only';
    END IF;

    RETURN QUERY
    SELECT 
        p.id,
        p.name,
        au.email::text, -- Cast to text to ensure compatibility
        p.phone,
        p.is_donor,
        COALESCE(p.is_blocked, false),
        p.created_at
    FROM profiles p
    JOIN auth.users au ON p.id = au.id
    ORDER BY p.created_at DESC;
END;
$$;

-- 6. GRANT PERMISSIONS
--------------------------------------------------------------------
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO anon;
GRANT ALL ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO authenticated;

SELECT '✅ PRODUCTION DEPLOYMENT SCRIPT COMPLETED SUCCESSFULLY' as status;
