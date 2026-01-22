-- FIX SCHEMA VIEW V2: Join profiles with auth.users correctly
-- profiles table is missing 'email' and 'created_at', so we fetch them from auth.users

DROP VIEW IF EXISTS admin_users_view;

CREATE OR REPLACE VIEW admin_users_view
WITH (security_invoker=false) -- Runs as owner (can access auth schema)
AS
SELECT 
    p.id,
    p.name,
    u.email, -- Get email from auth.users
    p.phone,
    p.is_donor,
    COALESCE(p.is_blocked, false) as is_blocked,
    u.created_at -- Get created_at from auth.users
FROM profiles p
JOIN auth.users u ON p.id = u.id
ORDER BY u.created_at DESC;

GRANT SELECT ON admin_users_view TO authenticated;
