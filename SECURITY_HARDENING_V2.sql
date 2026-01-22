-- ==========================================
-- SECURITY HARDENING SCRIPT V2 (2026-01-20)
-- Objective: Fix Function Return Type Conflicts (Error 42P13)
-- Guarantee: No Data Loss. Only upgrades Logic & Views.
-- ==========================================

-- 1. SECURE ADMIN CHECK (Centralized)
-- Precaution: Drop first to allow return type changes if needed
DROP FUNCTION IF EXISTS public.is_admin();

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public -- Secure search path
AS $$
DECLARE
  current_email text;
BEGIN
  -- Get email of executing user safely
  SELECT email INTO current_email FROM auth.users WHERE id = auth.uid();
  
  -- Hardcoded Admin List (Single Source of Truth)
  RETURN current_email IN ('shiva5pradi@gmail.com', 'lifelinkbgt@gmail.com', 'subash25032003@gmail.com');
END;
$$;


-- 2. FIX ADMIN USER VIEW LEAK
-- The old view allowed ANY authenticated user to see all emails. 
-- We DROP it and recreate it but REVOKE public access.

-- Drop dependent RPC first if it exists
DROP FUNCTION IF EXISTS get_admin_users_secure(); 
DROP VIEW IF EXISTS admin_users_view;

CREATE VIEW admin_users_view
WITH (security_invoker=false) -- Runs as owner (postgres) to access auth.users
AS
SELECT 
    p.id,
    p.name,
    u.email,
    p.phone,
    p.is_donor,
    COALESCE(p.is_blocked, false) as is_blocked,
    u.created_at
FROM profiles p
JOIN auth.users u ON p.id = u.id;

-- CRITICAL: Revoke default permissions from everyone
REVOKE ALL ON admin_users_view FROM anon, authenticated, public;


-- 3. SECURE RPC FOR ADMIN USER MANAGEMENT
-- Only Admins can call this.
CREATE OR REPLACE FUNCTION get_admin_users_secure()
RETURNS SETOF admin_users_view
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Strict Access Control
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Access Denied: Admin privileges required.';
  END IF;

  RETURN QUERY SELECT * FROM admin_users_view ORDER BY created_at DESC;
END;
$$;

-- Grant execute to authenticated users (The function internal check handles security)
GRANT EXECUTE ON FUNCTION get_admin_users_secure() TO authenticated;


-- 4. UPDATE RLS POLICIES TO USE is_admin()
-- PROFILES
DROP POLICY IF EXISTS "Users update own, Admins update all" ON profiles;
CREATE POLICY "Users update own, Admins update all" ON profiles FOR UPDATE USING (
    auth.uid() = id OR public.is_admin()
);

DROP POLICY IF EXISTS "Users delete own, Admins delete all" ON profiles;
CREATE POLICY "Users delete own, Admins delete all" ON profiles FOR DELETE USING (
    auth.uid() = id OR public.is_admin()
);

-- REQUESTS
DROP POLICY IF EXISTS "Users update own, Admins update all" ON requests;
CREATE POLICY "Users update own, Admins update all" ON requests FOR UPDATE USING (
    auth.uid() = user_id OR public.is_admin()
);

DROP POLICY IF EXISTS "Users soft-delete own, Admins delete all" ON requests;
CREATE POLICY "Users soft-delete own, Admins delete all" ON requests FOR DELETE USING (
    auth.uid() = user_id OR public.is_admin()
);

-- DONATION SUBMISSIONS
DROP POLICY IF EXISTS "Admins view all submissions" ON donation_submissions;
CREATE POLICY "Admins view all submissions" ON donation_submissions FOR SELECT USING (
    public.is_admin()
);

DROP POLICY IF EXISTS "Admins update submissions" ON donation_submissions;
CREATE POLICY "Admins update submissions" ON donation_submissions FOR UPDATE USING (
    public.is_admin()
);


-- 5. FIX REVEAL_CONTACT_SECURE (Enforce 5 Month Window)
-- FIX FOR ERROR 42P13: Explicitly DROP the function first to allow signature updates.
DROP FUNCTION IF EXISTS reveal_contact_secure(uuid);

CREATE OR REPLACE FUNCTION reveal_contact_secure(target_donor_id uuid)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  requestor_id uuid;
  log_count int;
  existing_log int;
  donor_phone text;
  window_start timestamp;
BEGIN
  requestor_id := auth.uid();
  
  -- 1. Check if log already exists (Idempotency)
  SELECT count(*) into existing_log FROM donor_access_logs 
  WHERE user_id = requestor_id AND donor_id = target_donor_id;
  
  IF existing_log > 0 THEN
    SELECT phone INTO donor_phone FROM profiles WHERE id = target_donor_id;
    RETURN json_build_object('phone', donor_phone, 'status', 'already_revealed');
  END IF;

  -- 2. Enforce 5-Month Sliding Window Quota
  -- "Max 5 credits in 5 months"
  window_start := now() - interval '5 months';
  
  SELECT count(*) INTO log_count 
  FROM donor_access_logs 
  WHERE user_id = requestor_id 
  AND created_at > window_start;
  
  IF log_count >= 5 THEN
    RAISE EXCEPTION 'Quota exceeded: You have used % credits in the last 5 months. Limit is 5.', log_count;
  END IF;

  -- 3. Insert Access Log
  INSERT INTO donor_access_logs (user_id, donor_id) VALUES (requestor_id, target_donor_id);
  
  -- 4. Return Phone
  SELECT phone INTO donor_phone FROM profiles WHERE id = target_donor_id;
  RETURN json_build_object('phone', donor_phone, 'status', 'revealed');
END;
$$;
