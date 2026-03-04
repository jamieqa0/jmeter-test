#!/bin/bash
# =============================================
# JMeter 성능 테스트 실행 스크립트 (Linux/Mac/WSL)
# =============================================

set -e

# JMeter 경로 설정
JMETER_HOME="${JMETER_HOME:-}"
if [ -z "$JMETER_HOME" ]; then
    # 일반적인 설치 경로 자동 탐색
    for path in /opt/apache-jmeter* ~/apache-jmeter* /usr/local/apache-jmeter*; do
        if [ -d "$path" ]; then
            JMETER_HOME="$path"
            break
        fi
    done
fi

if [ -z "$JMETER_HOME" ] || [ ! -f "$JMETER_HOME/bin/jmeter" ]; then
    echo "[ERROR] JMeter를 찾을 수 없습니다."
    echo "  JMETER_HOME 환경변수를 설정하세요:"
    echo "  export JMETER_HOME=/path/to/apache-jmeter-5.6"
    exit 1
fi

JMETER="$JMETER_HOME/bin/jmeter"
PROPERTIES_FILE="config/test.properties"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

# 도움말 출력
show_help() {
    cat << EOF

사용법: ./run-test.sh [smoke|load|stress] [옵션]

테스트 타입:
  smoke   - Smoke Test   (연결 확인, 1 user, 30초)
  load    - Load Test    (정상 부하, 50 users, 5분)
  stress  - Stress Test  (한계 부하, 200 users + spike 500 users)

옵션:
  --gui             GUI 모드로 실행
  --host=HOST       대상 호스트 지정 (기본: localhost)
  --port=PORT       대상 포트 지정   (기본: 8888)
  --threads=N       스레드 수 오버라이드
  --duration=N      테스트 시간(초) 오버라이드
  -h, --help        이 도움말 출력

예시:
  ./run-test.sh smoke
  ./run-test.sh load --gui
  ./run-test.sh stress --host=192.168.1.10 --port=9090
  ./run-test.sh load --threads=100 --duration=600

EOF
}

# 인수 없으면 도움말
if [ $# -eq 0 ]; then
    show_help
    exit 0
fi

TEST_TYPE="$1"
shift

GUI_MODE=false
EXTRA_PROPS=""

# 옵션 파싱
for arg in "$@"; do
    case $arg in
        --gui)
            GUI_MODE=true
            ;;
        --help|-h)
            show_help
            exit 0
            ;;
        --host=*)
            EXTRA_PROPS="$EXTRA_PROPS -Jtarget.host=${arg#*=}"
            ;;
        --port=*)
            EXTRA_PROPS="$EXTRA_PROPS -Jtarget.port=${arg#*=}"
            ;;
        --threads=*)
            EXTRA_PROPS="$EXTRA_PROPS -J${TEST_TYPE}.threads=${arg#*=}"
            ;;
        --duration=*)
            EXTRA_PROPS="$EXTRA_PROPS -J${TEST_TYPE}.duration=${arg#*=}"
            ;;
        *)
            echo "[WARN] 알 수 없는 옵션: $arg"
            ;;
    esac
done

# 테스트 플랜 선택
case "$TEST_TYPE" in
    smoke)
        JMX_FILE="test-plans/smoke-test.jmx"
        RESULT_FILE="results/smoke-test-${TIMESTAMP}.jtl"
        REPORT_DIR="reports/smoke-test-${TIMESTAMP}"
        ;;
    load)
        JMX_FILE="test-plans/load-test.jmx"
        RESULT_FILE="results/load-test-${TIMESTAMP}.jtl"
        REPORT_DIR="reports/load-test-${TIMESTAMP}"
        ;;
    stress)
        JMX_FILE="test-plans/stress-test.jmx"
        RESULT_FILE="results/stress-test-${TIMESTAMP}.jtl"
        REPORT_DIR="reports/stress-test-${TIMESTAMP}"
        ;;
    *)
        echo "[ERROR] 알 수 없는 테스트 타입: $TEST_TYPE"
        echo "사용 가능: smoke, load, stress"
        exit 1
        ;;
esac

echo ""
echo "=========================================="
echo " JMeter 성능 테스트 시작"
echo "=========================================="
echo " 테스트 타입: $TEST_TYPE"
echo " JMX 파일:   $JMX_FILE"
echo " 결과 파일:  $RESULT_FILE"
echo " 리포트:     $REPORT_DIR"
echo "=========================================="
echo ""

if [ "$GUI_MODE" = true ]; then
    echo "[GUI 모드] JMeter GUI 실행 중..."
    "$JMETER" -t "$JMX_FILE" -q "$PROPERTIES_FILE" $EXTRA_PROPS &
else
    echo "[CLI 모드] 테스트 실행 중..."
    "$JMETER" -n \
        -t "$JMX_FILE" \
        -q "$PROPERTIES_FILE" \
        -l "$RESULT_FILE" \
        -e -o "$REPORT_DIR" \
        $EXTRA_PROPS

    echo ""
    echo "=========================================="
    echo " 테스트 완료!"
    echo " 결과: $RESULT_FILE"
    echo " HTML 리포트: $REPORT_DIR/index.html"
    echo "=========================================="
    echo ""

    # 리포트 자동 열기 (Linux)
    if [ -f "$REPORT_DIR/index.html" ]; then
        if command -v xdg-open &> /dev/null; then
            xdg-open "$REPORT_DIR/index.html" 2>/dev/null &
        elif command -v open &> /dev/null; then
            open "$REPORT_DIR/index.html" 2>/dev/null &
        fi
    fi
fi
