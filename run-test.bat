@echo off
setlocal enabledelayedexpansion

REM =============================================
REM JMeter 성능 테스트 실행 스크립트 (Windows)
REM =============================================

REM JMeter 경로 설정 (환경에 맞게 수정)
set JMETER_HOME=%JMETER_HOME%
if "%JMETER_HOME%"=="" (
    echo [ERROR] JMETER_HOME 환경변수가 설정되지 않았습니다.
    echo   예: set JMETER_HOME=C:\apache-jmeter-5.6
    exit /b 1
)
set JMETER=%JMETER_HOME%\bin\jmeter.bat

REM 기본값 설정
set TEST_TYPE=%1
set PROPERTIES_FILE=config\test.properties
set TIMESTAMP=%date:~0,4%%date:~5,2%%date:~8,2%_%time:~0,2%%time:~3,2%%time:~6,2%
set TIMESTAMP=%TIMESTAMP: =0%

if "%TEST_TYPE%"=="" (
    echo.
    echo 사용법: run-test.bat [smoke^|load^|stress] [옵션]
    echo.
    echo  smoke   - Smoke Test   (연결 확인, 1 user, 30초)
    echo  load    - Load Test    (정상 부하, 50 users, 5분)
    echo  stress  - Stress Test  (한계 부하, 200 users + spike 500 users)
    echo.
    echo 옵션:
    echo  --gui   - GUI 모드로 실행 (결과 시각화)
    echo  --host  - 대상 호스트 지정 (예: --host=192.168.1.10)
    echo  --port  - 대상 포트 지정   (예: --port=9090)
    echo.
    echo 예시:
    echo  run-test.bat smoke
    echo  run-test.bat load --gui
    echo  run-test.bat stress --host=192.168.1.10 --port=9090
    echo.
    exit /b 0
)

REM 옵션 파싱
set GUI_MODE=false
set EXTRA_PROPS=

for %%a in (%*) do (
    if "%%a"=="--gui" set GUI_MODE=true
    if "%%a" NEQ "%1" if "%%a" NEQ "--gui" (
        set EXTRA_PROPS=!EXTRA_PROPS! -J%%a
    )
)

REM 테스트 플랜 선택
if /i "%TEST_TYPE%"=="smoke" (
    set JMX_FILE=test-plans\smoke-test.jmx
    set RESULT_FILE=results\smoke-test-%TIMESTAMP%.jtl
    set REPORT_DIR=reports\smoke-test-%TIMESTAMP%
) else if /i "%TEST_TYPE%"=="load" (
    set JMX_FILE=test-plans\load-test.jmx
    set RESULT_FILE=results\load-test-%TIMESTAMP%.jtl
    set REPORT_DIR=reports\load-test-%TIMESTAMP%
) else if /i "%TEST_TYPE%"=="stress" (
    set JMX_FILE=test-plans\stress-test.jmx
    set RESULT_FILE=results\stress-test-%TIMESTAMP%.jtl
    set REPORT_DIR=reports\stress-test-%TIMESTAMP%
) else (
    echo [ERROR] 알 수 없는 테스트 타입: %TEST_TYPE%
    echo 사용 가능: smoke, load, stress
    exit /b 1
)

echo.
echo ==========================================
echo  JMeter 성능 테스트 시작
echo ==========================================
echo  테스트 타입: %TEST_TYPE%
echo  JMX 파일:   %JMX_FILE%
echo  결과 파일:  %RESULT_FILE%
echo  리포트:     %REPORT_DIR%
echo ==========================================
echo.

if "%GUI_MODE%"=="true" (
    echo [GUI 모드] JMeter GUI 실행 중...
    start "" "%JMETER%" -t %JMX_FILE% -q %PROPERTIES_FILE% %EXTRA_PROPS%
) else (
    echo [CLI 모드] 테스트 실행 중...
    "%JMETER%" -n ^
        -t %JMX_FILE% ^
        -q %PROPERTIES_FILE% ^
        -l %RESULT_FILE% ^
        -e -o %REPORT_DIR% ^
        %EXTRA_PROPS%

    if errorlevel 1 (
        echo.
        echo [ERROR] 테스트 실행 실패!
        exit /b 1
    )

    echo.
    echo ==========================================
    echo  테스트 완료!
    echo  결과: %RESULT_FILE%
    echo  HTML 리포트: %REPORT_DIR%\index.html
    echo ==========================================
    echo.

    REM 리포트 자동 열기
    if exist "%REPORT_DIR%\index.html" (
        echo HTML 리포트를 브라우저에서 여는 중...
        start "" "%REPORT_DIR%\index.html"
    )
)

endlocal
