-- ==========================================
-- COMPLETE EMERGENCY FIX FOR REQUESTS TABLE
-- ==========================================
-- This script completely rebuilds the requests table schema and RLS policies
-- Run this ONCE to fix all issues

-- 1. Drop and recreate table with ALL columns
DROP TABLE IF EXISTS public.requests CASCADE;

CREATE TABLE public.requests (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id uuid REFERENCES auth.users(id) NOT NULL,
    patient_name text NOT NULL,
    blood_group text NOT NULL,
    hospital text NOT NULL,
    mrid text,
    contact_number text NOT NULL,
    units integer DEFAULT 1,
    date_required date NOT NULL,
    state text DEFAULT 'Kerala',
    district text NOT NULL,
    status text DEFAULT 'active',
    approval_status text DEFAULT 'pending',
    rejection_reason text,
    is_deleted boolean DEFAULT false,
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now()
);

-- 2. Enable RLS
ALTER TABLE public.requests ENABLE ROW LEVEL SECURITY;

-- 3. Create ALL necessary policies
-- Policy A: Public can view approved requests
CREATE POLICY "Users can view approved requests" 
ON public.requests FOR SELECT 
USING (approval_status = 'approved' AND is_deleted = false);

-- Policy B: Users can view their own requests
CREATE POLICY "Users can view own requests" 
ON public.requests FOR SELECT 
USING (auth.uid() = user_id);

-- Policy C: Users can INSERT requests (CRITICAL)
CREATE POLICY "Users can insert requests" 
ON public.requests FOR INSERT 
WITH CHECK (auth.uid() = user_id);

-- Policy D: Users can UPDATE their own requests
CREATE POLICY "Users can update own requests" 
ON public.requests FOR UPDATE 
USING (auth.uid() = user_id);

-- Policy E: Admin can view ALL
CREATE POLICY "Admin can view all" 
ON public.requests FOR SELECT 
TO authenticated 
USING (
    (SELECT email FROM auth.users WHERE id = auth.uid()) = 'shiva5pradi@gmail.com'
);

-- Policy F: Admin can update ALL
CREATE POLICY "Admin can update all" 
ON public.requests FOR UPDATE 
TO authenticated 
USING (
    (SELECT email FROM auth.users WHERE id = auth.uid()) = 'shiva5pradi@gmail.com'
);

-- 4. Grant permissions
GRANT SELECT, INSERT, UPDATE ON public.requests TO authenticated;

-- Done
DO $$
BEGIN
    RAISE NOTICE 'Requests table completely rebuilt with all columns and policies.';
END $$;
