@echo off
setlocal
cd /d "%~dp0android"
call gradlew.bat :app:testDebugUnitTest :app:lintDebug :app:assembleDebug
if errorlevel 1 exit /b 1
if not exist ..\releases mkdir ..\releases
copy /Y app\build\outputs\apk\debug\app-debug.apk ..\releases\TouchWall-debug.apk
