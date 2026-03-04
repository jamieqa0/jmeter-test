# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 프로젝트 개요

JMeter 기반 HTTP 성능/스트레스 테스트 프로젝트. 기본 대상: `http://localhost:8888/`

## 사전 요구사항

- JMeter 5.6+ 설치: https://jmeter.apache.org/download_jmeter.cgi
- `JMETER_HOME` 환경변수 설정 필수

```bat
set JMETER_HOME=C:\apache-jmeter-5.6
```

## 실행 명령어

```bat
run-test.bat smoke                              # 연결 확인 (1 user, 30초)
run-test.bat load                               # 정상 부하 (50 users, 5분)
run-test.bat stress                             # 한계 부하 (200 users) + 스파이크 (500 users)
run-test.bat load --gui                         # JMeter GUI 모드
run-test.bat load --host=192.168.1.10 --port=9090  # 대상 서버 변경
run-test.bat load --threads=100 --duration=600  # 파라미터 오버라이드
```

Linux/WSL: `./run-test.sh [smoke|load|stress] [옵션]`

JMeter 직접 실행:
```bat
%JMETER_HOME%\bin\jmeter.bat -n -t test-plans\load-test.jmx -q config\test.properties -l results\out.jtl -e -o reports\out
```

## 핵심 설계

**설정 주입 방식**: 모든 부하 파라미터(스레드 수, 램프업, 지속 시간)와 서버 정보는 `config/test.properties`에서 관리. JMX 파일 내부에서 `${__P(property.key, default)}` 함수로 읽어들임. CLI에서 `-Jproperty=value`로 개별 오버라이드 가능.

**결과 저장**: 실행마다 타임스탬프 기반 파일 생성 (`results/load-test-20260305_143000.jtl`). `-e -o` 플래그로 HTML 리포트 자동 생성 후 브라우저 자동 오픈.

**stress-test.jmx 구조**: `serialize_threadgroups=true` 설정으로 Phase 1(Stress, 200 users, 120초 램프업) 완료 후 Phase 2(Spike, 500 users, 10초 램프업) 순차 실행.

## 엔드포인트 추가

`load-test.jmx`의 `GET /api/health` 샘플러(`enabled="false"`)를 참고해 복사/추가. `enabled="false"` → `enabled="true"` 변경으로 활성화. Think Time 타이머(`ConstantTimer`)도 동일하게 활성화 가능.

## 부하 파라미터 수정

`config/test.properties`에서 각 테스트 타입별 `threads`, `rampup`, `duration` 값 변경. 또는 실행 시 `--threads=N --duration=N` 옵션으로 일회성 오버라이드.

## gitignore 권장

`results/` 와 `reports/` 디렉토리는 자동 생성되는 대용량 파일이므로 `.gitignore`에 추가 권장.
