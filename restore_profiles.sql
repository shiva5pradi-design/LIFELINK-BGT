-- ==========================================
-- SAFE PROFILE RESTORATION SCRIPT (FIXED)
-- ==========================================
-- This script safely inserts a profile for any user in auth.users
-- who does not currently have a row in public.profiles.
-- Fixed: Removed 'email' column as it doesn't exist in profiles table.

INSERT INTO public.profiles (id, name, is_donor, created_at, updated_at)
SELECT 
    id, 
    -- Try to get name from metadata, otherwise use empty string (user can update later)
    COALESCE(raw_user_meta_data->>'full_name', 'User ' || substring(id::text from 1 for 4)) as name,
    false as is_donor,
    created_at,
    NOW()
FROM auth.users
WHERE id NOT IN (SELECT id FROM public.profiles)
ON CONFLICT (id) DO NOTHING;

-- Result Message
DO $$
DECLARE
    restored_count INT;
BEGIN
    SELECT COUNT(*) INTO restored_count 
    FROM public.profiles 
    WHERE updated_at > (NOW() - INTERVAL '1 minute');
    
    RAISE NOTICE 'Restored % missing profiles from auth.users.', restored_count;
END $$;
