-- ENFORCE SERVICE HOURS IMPLEMENTATION
-- Run this in Supabase SQL Editor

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
  v_current_hour INT;
BEGIN
  -- 0. TIME VALIDATION (IST: UTC+5:30)
  --    Get current hour in IST
  SELECT EXTRACT(HOUR FROM (NOW() AT TIME ZONE 'UTC' + INTERVAL '5 hours 30 minutes')) INTO v_current_hour;

  --    Check if before 8 AM or after 5 PM (17:00)
  IF v_current_hour < 8 OR v_current_hour >= 17 THEN
    RAISE EXCEPTION 'Service Closed: Contact details are only available between 8:00 AM and 5:00 PM IST.';
  END IF;

  -- Get current user ID consistently
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- 1. Check if already revealed in current window (Idempotency)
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

  -- 3. Enforce Quota Limit
  IF v_count >= v_limit THEN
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
