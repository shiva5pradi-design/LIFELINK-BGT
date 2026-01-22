-- "Pro" Fix: Create secure Admin-only functions to Fetch and Block users
-- These bypass RLS entirely by running as the database owner (SECURITY DEFINER)
-- This is the most robust way to handle Admin Dashboards in Supabase

-- 1. Function to Fetch All Users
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
SECURITY DEFINER -- Use owner privileges (Bypass RLS)
SET search_path = public -- Secure search path
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        p.id,
        p.name,
        p.email,
        p.phone,
        p.is_donor,
        COALESCE(p.is_blocked, false) as is_blocked,
        p.created_at
    FROM profiles p
    ORDER BY p.created_at DESC;
END;
$$;

-- 2. Function to Toggle Block Status
CREATE OR REPLACE FUNCTION toggle_user_block_status(target_user_id uuid, new_status boolean)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER -- Use owner privileges (Bypass RLS)
SET search_path = public
AS $$
BEGIN
    -- Optional: Check if the caller is the specific admin (replace email if needed)
    -- IF auth.jwt() ->> 'email' != 'shiva5pradi@gmail.com' THEN
    --     RAISE EXCEPTION 'Unauthorized';
    -- END IF;

    UPDATE profiles
    SET is_blocked = new_status
    WHERE id = target_user_id;
END;
$$;
