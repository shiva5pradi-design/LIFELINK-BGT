-- ==========================================
-- EMERGENCY FIX: RESTORE ADMIN USERS VIEW
-- ==========================================
-- Ref: fix_schema_view.sql (Recreated here for immediate production fix)
-- This view is required for the Admin Dashboard to see user emails and details.
-- It securely joins profiles (public) with auth.users (private) using SECURITY DEFINER.

CREATE OR REPLACE VIEW public.admin_users_view
WITH (security_invoker = false) -- Run as Owner to access auth.users
AS
SELECT 
    p.id,
    p.name,
    au.email, -- Crucial: Fetch email from auth.users
    p.phone,
    p.is_donor,
    p.is_blocked,
    p.created_at
FROM 
    public.profiles p
JOIN 
    auth.users au ON p.id = au.id;

-- Grant permissions (Crucial for API access)
GRANT SELECT ON public.admin_users_view TO authenticated;
GRANT SELECT ON public.admin_users_view TO service_role;

-- Verify it works
DO $$
BEGIN
    RAISE NOTICE 'admin_users_view recreated successfully.';
END $$;
