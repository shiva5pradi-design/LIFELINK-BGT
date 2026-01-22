# Time Restriction Feature

I have implemented the strict time restriction (8:00 AM - 5:00 PM IST).

## Security Note

The time logic is enforced on both the **Frontend** (for user experience) and the **Backend** (for security). Even if someone tries to hack the API outside of service hours, the database will reject the request.

## ⚠️ CRITICAL STEP: Run Database Script

You **MUST** run the SQL script for the backend enforcement to work.

1.  Open **Supabase Dashboard** > **SQL Editor**.
2.  Copy code from **`TIME_RESTRICTION_LOGIC.sql`**.
3.  Click **Run**.

## How to Test

1.  **Frontend Test**:
    *   The app automatically checks the current time.
    *   If it is between 8 AM - 5 PM IST, everything works as normal.
    *   If you want to simulate "Closed" state, you can temporarily edit `src/context/BloodContext.jsx` and change the hours logic (e.g. `return false;`).

2.  **Backend Test**:
    *   Try to click "Reveal Contact" outside of hours (if you force the UI). You will see a "Service Closed" error from the server.
