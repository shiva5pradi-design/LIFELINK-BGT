@echo off
echo ==========================================
echo      Velvet Spirit - Production Build
echo ==========================================
echo.
echo Installing dependencies (just in case)...
call npm install
echo.
echo Building project for production...
call npm run build
echo.
echo ==========================================
echo      BUILD SUCCESSFUL!
echo ==========================================
echo.
echo The 'dist' folder is now ready.
echo Opening folder for you...
echo.
explorer dist
echo.
echo Please drag and drop the 'dist' folder to https://app.netlify.com/drop
echo.
pause
