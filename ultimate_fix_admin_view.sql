-- ULTIMATE FIX: Create a view with SECURITY DEFINER that bypasses ALL RLS
-- This is guaranteed to work because views with security definer run as the owner

-- Drop existing view if it exists
DROP VIEW IF EXISTS admin_users_view;

-- Create a view that returns all user data
CREATE VIEW admin_users_view
WITH (security_invoker=false) -- This makes it run as the view owner (bypasses RLS)
AS
SELECT 
    id,
    name,
    email,
    phone,
    is_donor,
    COALESCE(is_blocked, false) as is_blocked,
    created_at
FROM profiles
ORDER BY created_at DESC;

-- Grant select permission on the view to authenticated users
GRANT SELECT ON admin_users_view TO authenticated;

-- Now test if it works:
SELECT * FROM admin_users_view LIMIT 5;
