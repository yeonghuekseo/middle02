# 🍓 Ddalgi Farm - 농장 모니터링 & 로봇 제어 시스템

스마트 팜 내 환경 데이터(온도/습도 등) 실시간 시각화 모니터링 및 농장 순찰 로봇 제어를 위한 Flutter 기반 모바일 애플리케이션입니다.

---

## 📌 주요 기능 (Key Features)

1. **사용자 인증 (Authentication)**
   * **로그인 & 회원가입**: REST API 기반의 안전한 계정 등록 및 사용자 인증 처리

2. **과일 선택 및 로봇 통합 제어 (Selection & Control)**
   * **과일별 진입 카드**: 딸기, 사과, 포도, 복숭아 등 원하는 과일의 대시보드로 손쉬운 이동
   * **로봇 제어 패널 (4:1 가로 레이아웃)**:
      * **2단 슬라이더**: `[0.0: 정지]` ↔ `[1.0: 동작(순찰)]` 모드 스위칭
      * **원터치 귀환 버튼**: 독립적인 원복(`return_home`) 명령 전송

3. **실시간 환경 대시보드 (Real-time Dashboard)**
   * **이력 데이터 조회**: REST GET 요청으로 초기 수집 데이터 복원 및 차트 구성
   * **MQTT 실시간 스트리밍**: 실시간 센서 수신 데이터를 `fl_chart` 기반의 꺾은선 그래프로 동적 갱신

4. **중앙 집중형 네트워크 구성 (`ApiConfig`)**
   * HTTP REST API 및 MQTT 통신 주소를 단일 파일(`lib/api_config.dart`)로 모듈화하여 유연한 IP/포트 변경 관리 지원

---

## 🏗️ 시스템 아키텍처 및 통신 구조

```text
[ Flutter Mobile App ]
     │
     ├── 1. HTTP REST API (JSON) ──► [ Flask / Backend Server : 12345 ]
     │      - /api/auth/login
     │      - /api/auth/signup
     │      - /api/robot/command
     │      - /api/app/dashboard/logs
     │
     └── 2. MQTT Protocol ─────────► [ MQTT Broker : 1883 ]
            - Topic: ddalgi/env/log/{fruit_code}