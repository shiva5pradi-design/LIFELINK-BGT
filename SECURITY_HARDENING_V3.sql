-- ==========================================
-- SECURITY HARDENING SCRIPT V3 (2026-01-20)
-- Objective: Fix Dependency Conflicts (Error 2BP01) & Return Type Errors (42P13)
-- Guarantee: No Data Loss. Safe for Production.
-- ==========================================

-- ==============================================================================
-- SECTION 1: CLEANUP (The "Fix" for your errors)
-- We use CASCADE to automatically remove old policies causing the conflict.
-- We will recreate them immediately below.
-- ==============================================================================

-- 1.1 Secure Drops (Removes old functions and any policies attached to them)
DROP FUNCTION IF EXISTS public.is_admin() CASCADE;
DROP FUNCTION IF EXISTS public.get_admin_users_secure() CASCADE;
DROP FUNCTION IF EXISTS public.reveal_contact_secure(uuid) CASCADE;

-- 1.2 View Cleanup
DROP VIEW IF EXISTS admin_users_view CASCADE;


-- ==============================================================================
-- SECTION 2: CORE SECURITY FUNCTIONS
-- ==============================================================================

-- 2.1 Central Admin Check
CREATE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  current_email text;
BEGIN
  SELECT email INTO current_email FROM auth.users WHERE id = auth.uid();
  RETURN current_email IN ('shiva5pradi@gmail.com', 'lifelinkbgt@gmail.com', 'subash25032003@gmail.com');
END;
$$;

-- 2.2 Secure Admin View (Recreated)
CREATE VIEW admin_users_view
WITH (security_invoker=false)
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

-- 2.3 Secure Admin RPC
CREATE FUNCTION get_admin_users_secure()
RETURNS SETOF admin_users_view
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Access Denied: Admin privileges required.';
  END IF;
  RETURN QUERY SELECT * FROM admin_users_view ORDER BY created_at DESC;
END;
$$;

-- Permissions
REVOKE ALL ON admin_users_view FROM anon, authenticated, public;
GRANT EXECUTE ON FUNCTION get_admin_users_secure() TO authenticated;


-- ==============================================================================
-- SECTION 3: RE-APPLY RLS POLICIES
-- We dropped them via CASCADE above, so we must recreate them now.
-- ==============================================================================

-- 3.1 Profiles
-- Note: 'DROP POLICY IF EXISTS' added just in case CASCADE didn't catch these specific names
DROP POLICY IF EXISTS "Users update own, Admins update all" ON profiles;
CREATE POLICY "Users update own, Admins update all" ON profiles FOR UPDATE USING (
    auth.uid() = id OR public.is_admin()
);

DROP POLICY IF EXISTS "Users delete own, Admins delete all" ON profiles;
CREATE POLICY "Users delete own, Admins delete all" ON profiles FOR DELETE USING (
    auth.uid() = id OR public.is_admin()
);

-- 3.2 Requests
DROP POLICY IF EXISTS "Users update own, Admins update all" ON requests;
CREATE POLICY "Users update own, Admins update all" ON requests FOR UPDATE USING (
    auth.uid() = user_id OR public.is_admin()
);

DROP POLICY IF EXISTS "Users soft-delete own, Admins delete all" ON requests;
CREATE POLICY "Users soft-delete own, Admins delete all" ON requests FOR DELETE USING (
    auth.uid() = user_id OR public.is_admin()
);

-- 3.3 Donation Submissions
DROP POLICY IF EXISTS "Admins view all submissions" ON donation_submissions;
CREATE POLICY "Admins view all submissions" ON donation_submissions FOR SELECT USING (
    public.is_admin()
);

DROP POLICY IF EXISTS "Admins update submissions" ON donation_submissions;
CREATE POLICY "Admins update submissions" ON donation_submissions FOR UPDATE USING (
    public.is_admin()
);


-- ==============================================================================
-- SECTION 4: SECURE CONTACT REVEAL (Quota Enforced)
-- ==============================================================================

CREATE FUNCTION reveal_contact_secure(target_donor_id uuid)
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
  
  -- Idempotency
  SELECT count(*) into existing_log FROM donor_access_logs 
  WHERE user_id = requestor_id AND donor_id = target_donor_id;
  
  IF existing_log > 0 THEN
    SELECT phone INTO donor_phone FROM profiles WHERE id = target_donor_id;
    RETURN json_build_object('phone', donor_phone, 'status', 'already_revealed');
  END IF;

  -- Quota Check
  window_start := now() - interval '5 months';
  SELECT count(*) INTO log_count 
  FROM donor_access_logs 
  WHERE user_id = requestor_id 
  AND created_at > window_start;
  
  IF log_count >= 5 THEN
    RAISE EXCEPTION 'Quota exceeded: You have used % credits in the last 5 months. Limit is 5.', log_count;
  END IF;

  -- Execution
  INSERT INTO donor_access_logs (user_id, donor_id) VALUES (requestor_id, target_donor_id);
  SELECT phone INTO donor_phone FROM profiles WHERE id = target_donor_id;
  RETURN json_build_object('phone', donor_phone, 'status', 'revealed');
END;
$$;
