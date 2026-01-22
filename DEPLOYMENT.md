# Production Deployment Guide

## 1. Database Updates (Supabase)
You need to apply the logic changes (Strict Mode 5/5 & Service Hours) to your production database.

1.  Open your **Production** Supabase Dashboard.
2.  Go to the **SQL Editor**.
3.  Open the file `PROD_DEPLOYMENT_SQL.sql` from your project folder.
4.  Copy the entire content and paste it into the SQL Editor.
5.  Click **Run**.

## 2. Environment Variables
Ensure your Production hosting (e.g., Netlify/Vercel) has the correct environment variables set:

- `VITE_SUPABASE_URL`: Your Production Supabase URL.
- `VITE_SUPABASE_ANON_KEY`: Your Production Supabase Anon Key.

## 3. Build & Deploy
Run the build command to generate the production assets:

```bash
npm run build
```

This will create a `dist` folder. Upload this folder to your hosting provider.
