-- STRICT CONTACT LIMIT IMPLEMENTATION
-- Run this in Supabase SQL Editor

-- 1. Create a secure RPC function to handle contact reveals with strict limits
--    This replaces client-side logic to prevent bypassing via API
CREATE OR REPLACE FUNCTION reveal_contact_secure(target_donor_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID;
  v_count INT;
  v_limit INT := 5; -- Max 5 contacts
  v_window INTERVAL := '5 months'; -- 5 Month window
  v_oldest_log TIMESTAMP;
  v_next_reset TIMESTAMP;
BEGIN
  -- Get current user ID consistently
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- Check if user exists in profiles (optional integrity check)
  
  -- 1. Check if already revealed in current window (Idempotency)
  --    Re-viewing the same donor does not consume a new credit
  IF EXISTS (
    SELECT 1 FROM donor_access_logs 
    WHERE user_id = v_user_id 
    AND donor_id = target_donor_id
    AND created_at > NOW() - v_window
  ) THEN
    RETURN jsonb_build_object('success', true, 'message', 'Already revealed', 'status', 'existing');
  END IF;

  -- 2. Count usages in window
  SELECT COUNT(*)
  INTO v_count
  FROM donor_access_logs
  WHERE user_id = v_user_id
  AND created_at > NOW() - v_window;

  -- 3. Enforce Limit
  IF v_count >= v_limit THEN
    -- Find when the quota allows a new view (time when the oldest log expires)
    SELECT MIN(created_at) + v_window INTO v_next_reset
    FROM donor_access_logs
    WHERE user_id = v_user_id
    AND created_at > NOW() - v_window;
    
    RAISE EXCEPTION 'Limit Reached: You have viewed % contacts. Access disabled until %', v_limit, to_char(v_next_reset, 'DD Mon YYYY');
  END IF;

  -- 4. Insert log
  INSERT INTO donor_access_logs (user_id, donor_id)
  VALUES (v_user_id, target_donor_id);

  RETURN jsonb_build_object('success', true, 'remaining', v_limit - (v_count + 1), 'status', 'new');
END;
$$;

-- 2. Grant permission
GRANT EXECUTE ON FUNCTION reveal_contact_secure(UUID) TO authenticated;

-- 3. Comment for documentation
COMMENT ON FUNCTION reveal_contact_secure IS 'Reveals donor contact if user is within the 5-contact/5-month quota.';
