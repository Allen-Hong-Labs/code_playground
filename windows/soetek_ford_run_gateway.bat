@echo off

@REM Setup Color
set "reset=[0m"
set "red=[31m"
set "green=[32m"
set "yellow=[33m"
set "blue=[34m"
set "white=[37m"

echo %white%
echo ==================================================
echo %white%
echo %yellow%Step 1: Check if the Docker image exists.%reset%

set "image_load=0"
set image_name=gateway-image
docker images | findstr %image_name% > nul

if %errorlevel% neq 0 (
    echo Image %image_name% not found, loading image...%red%^(This action may take more than 30 seconds^)%reset%

    docker load -i %image_name%.tar > load_error.log 2>&1
    set "image_load=1"
) else (
    echo Image %image_name% exists. Next step.
)

if %image_load% == 1 (
    if %errorlevel% neq 0 (
        echo %red%Error loading image. Check load_error.log for details.%reset%
        exit /b 1
    )
    del load_error.log
    echo %green%Finished loading.%reset%
) 

echo %white%
echo ==================================================
echo %white%
echo %yellow%Step 2: Check if the Docker container exists%reset%

docker ps -l | findstr %image_name% > nul

if %errorlevel% equ 0 (
    echo Container gateway found, removing...
    docker rm -f gateway > rm_error.log 2>&1
    if %errorlevel% neq 0 (
        echo %red%Error removing container. Check rm_error.log for details.%reset%
        exit /b 1
    )
    del rm_error.log
    echo %green%Finished removing.%reset%
) else (
    echo Container gateway not found. Skipping removal step.
)

echo %white%
echo ==================================================
echo %white%
echo %yellow%Step 3: Run Docker Container%reset%

set "TARGET=http://192.168.13.90:9083/ws"
set "PORT=9082"
set "DEFAULT_MES=http://172.31.1.5:9090/ws"
set "DEFAULT_NGAVES=http://www.ngavs.taiwan.ford.com:9082/NGAVSExternalCWS/AssemblyPlantBuildSchedule_TrackingService"


echo %blue%Environment Setup:
echo You can enter the target URL here, 
echo or enter %green%'mes'%blue% or %green%'ngavs'%blue% to use the default values.
echo Afterward, all requests passing through the gateway will be forwarded to the target URL.
echo %blue%
echo (option) mes: %DEFAULT_MES%
echo (option) ngavs: %DEFAULT_NGAVES%
echo %reset%
set /p TARGET_URL="Enter value for TARGET (default: %TARGET%):"
set /p RUN_PORT="Enter value for PORT (default: %PORT%): "

if "%TARGET_URL%"=="" set "TARGET_URL=%TARGET%"
if "%TARGET_URL%"=="mes" set "TARGET_URL=%DEFAULT_MES%"
if "%TARGET_URL%"=="ngavs" set "TARGET_URL=%DEFAULT_NGAVES%"

if "%RUN_PORT%"=="" set "RUN_PORT=%PORT%"

echo %white%
echo ==================================================
echo %white%
echo %yellow%All settings completed, preparing to start the gateway. Please check gateway.log for details.%reset%
echo %yellow%You can press CTRL + C to stop gateway%reset%

echo %green%TARGET_URL: %TARGET_URL%%reset%
echo %reen%GATEWAY_PORT: %RUN_PORT%%reset%
docker run -p %RUN_PORT%:8080 --name gateway -e endpoint.target=%TARGET_URL% %image_name% > gateway.log 2>&1
