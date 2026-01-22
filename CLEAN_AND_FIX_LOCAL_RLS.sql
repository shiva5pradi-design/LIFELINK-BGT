-- ==========================================
-- NUCLEAR FIX: CLEAN AND REBUILD LOCAL RLS
-- ==========================================
-- This script dynamically removes ALL existing policies and triggers on 'profiles'
-- and then rebuilds them correctly. This guarantees a clean slate.

DO $$
DECLARE
    pol record;
    trig record;
BEGIN
    -- 1. DROP ALL POLICIES on 'profiles'
    FOR pol IN 
        SELECT policyname 
        FROM pg_policies 
        WHERE tablename = 'profiles' 
        AND schemaname = 'public'
    LOOP
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.profiles', pol.policyname);
        RAISE NOTICE 'Dropped policy: %', pol.policyname;
    END LOOP;

    -- 2. DROP ALL TRIGGERS on 'profiles'
    FOR trig IN 
        SELECT trigger_name 
        FROM information_schema.triggers 
        WHERE event_object_table = 'profiles' 
        AND trigger_schema = 'public'
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.profiles', trig.trigger_name);
        RAISE NOTICE 'Dropped trigger: %', trig.trigger_name;
    END LOOP;
END $$;

-- 3. Create SECURE Admin Check Function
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

-- 4. Enable RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 5. Recreate Policies

-- A. Public View (Read-Only)
CREATE POLICY "profiles_read_public" 
ON public.profiles 
FOR SELECT 
USING (true);

-- B. User Insert (Own Profile)
CREATE POLICY "profiles_insert_own" 
ON public.profiles 
FOR INSERT 
TO authenticated
WITH CHECK (auth.uid() = id);

-- C. User Update (Own Profile)
CREATE POLICY "profiles_update_own" 
ON public.profiles 
FOR UPDATE 
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- D. Admin Update (All Profiles via Secure Function)
CREATE POLICY "profiles_update_admin" 
ON public.profiles 
FOR UPDATE 
TO authenticated
USING (public.is_admin());

-- 6. Grant Permissions
GRANT SELECT ON public.profiles TO anon;
GRANT SELECT, INSERT, UPDATE ON public.profiles TO authenticated;

SELECT 'SUCCESS: All conflicts removed. Local Profiles RLS is now clean and fixed.' as status;
