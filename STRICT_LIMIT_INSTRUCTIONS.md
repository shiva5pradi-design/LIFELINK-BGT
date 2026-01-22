# Strict Contact Limit Implementation

I have implemented the strict contact limit feature as requested.

## Key Changes

1.  **Strict Limit Rule**:
    *   Users get **5 contact credits**.
    *   These credits refresh on a **5-month rolling window**.
    *   This logic is enforced at the **Database Level** to prevent API bypass.
    *   Limit applies regardless of requests raised.

2.  **Database Security**:
    *   Created a secure function `reveal_contact_secure`.
    *   Checks "Last 5 Months" usage history before allowing access.
    *   Prevents bypassing via UI manipulation.

3.  **Frontend Updates**:
    *   Updated `BloodContext` to track credits based on the 5-month rule.
    *   Updated `FindDonors` page to show remaining credits.
    *   Removed "request-based" credit earning logic.

---

## ⚠️ CRITICAL STEP: Run Database Script

You **MUST** run the newly created SQL script for this feature to work.

1.  Open **Supabase Dashboard** > **SQL Editor**.
2.  Copy code from **`STRICT_LIMIT_LOGIC.sql`** (in your file explorer).
3.  Click **Run**.

Without this script, the "Reveal Contact" button will fail with an error.

---

## Usage
- Go to **Find Donors**.
- You will see "Reveal Contact (5 left)".
- After 5 reveals, it will lock and say "Contact limit reached".
- The lock resets automatically as your older reveals expire (after 5 months).
