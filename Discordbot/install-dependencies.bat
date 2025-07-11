@echo off
echo Installing Discord bot dependencies...
cd /d "%~dp0"
npm install
echo.
echo Dependencies installed successfully!
echo You can now run the bot with: npm start
pause
