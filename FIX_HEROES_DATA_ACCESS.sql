-- Secure RPC to fetch verified heroes publicly
-- Using SECURITY DEFINER to bypass strict RLS on profiles table
-- but only exposing safe, specific columns.

CREATE OR REPLACE FUNCTION get_public_heroes()
RETURNS TABLE (
    name text,
    blood_group text,
    district text,
    verified_donations_count integer,
    last_verified_donation_date timestamptz
) 
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT 
    name,
    blood_group,
    district,
    COALESCE(verified_donations_count, 0) as verified_donations_count,
    last_verified_donation_date
  FROM profiles
  WHERE is_verified_donor = true
  ORDER BY verified_donations_count DESC;
$$;

-- Grant execute permission to public (anon) and authenticated users
GRANT EXECUTE ON FUNCTION get_public_heroes() TO anon, authenticated, service_role;
