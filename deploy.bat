@echo off
REM Batch deployment script for Kurall App
REM Usage: deploy.bat [environment]
REM Example: deploy.bat dev

setlocal

set ENVIRONMENT=%1
if "%ENVIRONMENT%"=="" set ENVIRONMENT=dev

echo.
echo ================================
echo Kurall App Deployment Script
echo Environment: %ENVIRONMENT%
echo ================================
echo.

echo [1/5] Installing dependencies...
call npm install
if errorlevel 1 (
    echo ERROR: Failed to install dependencies
    exit /b 1
)

echo.
echo [2/5] Running tests...
call npm test
if errorlevel 1 (
    echo ERROR: Tests failed
    exit /b 1
)

echo.
echo [3/5] Building TypeScript...
call npm run build
if errorlevel 1 (
    echo ERROR: TypeScript compilation failed
    exit /b 1
)

echo.
echo [4/5] Building SAM application...
call sam build
if errorlevel 1 (
    echo ERROR: SAM build failed
    exit /b 1
)

echo.
echo [5/5] Deploying to AWS...
call sam deploy --config-env %ENVIRONMENT%
if errorlevel 1 (
    echo ERROR: Deployment failed
    exit /b 1
)

echo.
echo ================================
echo Deployment completed successfully!
echo ================================

endlocal