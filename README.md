# 🚗 ETA Mobile App (Flutter)

웹 서비스 **ETA**([../eta](file:///Users/ad1225/Documents/viram/eta))를 위한 **iOS / Android 모바일 크로스 플랫폼 애플리케이션**입니다.  
기존 별도의 **Traccar Client 앱을 이 앱 하나로 완벽하게 대체**하여, 목적지 검색부터 카카오 경로 생성, ETA 계산, 위치 실시간 백그라운드 전송까지 단 하나의 스마트폰 앱에서 처리할 수 있습니다.

---

## 🌟 핵심 특징 (Key Features)

### 1. 📡 자체 Traccar Client 통합 (Traccar Client Replacement)
- **독립 Traccar 앱 필요 없음**: 앱 내부에 백그라운드 위치 송신 엔진이 내장되어 외부 Traccar Client 앱을 켜거나 끌 필요가 없습니다.
- **자동 수신 모드 (Auto Tracking)**: 트립 출발(시작) 버튼을 누르면 자동으로 위치 전송 서비스가 활성화되고, 주행이 종료되거나 목적지 도착 시 자동으로 중단되어 **배터리 소모를 대폭 절감**합니다.
- **수동 스위치 및 커스텀 설정**:
  - 위치 전송 수동 ON/OFF 토글
  - 전송 주기 자유 조절 (1초 고정밀 ~ 30초 절전)
  - 서버 URL 및 Device ID 자유 변경
  - 실시간 위치 전송 성공/실패 HTTP 로그 모니터링

### 2. 🗺️ 출발지 & 목적지 경로 탐색 및 트립 생성
- **카카오 장소 검색 API 프록시 연동**: 앱 내에서 바로 출발지/목적지(예: 강남역, 판교 테크노밸리 등)를 검색
- **실시간 ETA 산출 및 마커 시드**: 트립 생성 시 서버가 카카오 길찾기 API로 실시간 경로(Polyline) 및 도착 예상시간(ETA)을 계산하고 마커를 초기 시드
- **원클릭 카카오톡 / 시스템 링크 공유**: 수신자용 실시간 위치 웹 보기 링크 (`https://eta.viram.dev/t/<token>`) 생성 및 공유

### 3. 🏎️ 운전자용 실시간 내비게이션 & 대시보드
- **실시간 속도계 (Speedometer)**: 폰 GPS 기반 속도(km/h, knots) 동적 미터기
- **진행률 (Progress Bar)**: 단조 증가 보장 진행률 바 및 도착 남은시간 실시간 카운트다운
- **인터랙티브 지도 (Interactive Map)**: 경로 폴라인, 출발 핀, 목적지 핀, 차량 실시간 위치 펄스 애니메이션 마커
- **Socket.IO & Polling 듀얼 동기화**: 백엔드와 양방향 소켓 통신으로 화면 갱신

---

## 🏗️ 기술 스택 (Tech Stack)

- **Framework**: Flutter (Dart 3)
- **State Management**: Provider (MultiProvider)
- **Map & Location**: `flutter_map`, `latlong2`, `geolocator`
- **Background Engine**: Android Foreground Service + iOS Background Location
- **Network**: `http`, `socket_io_client`
- **Local Persistence**: `shared_preferences`, `flutter_secure_storage`
- **Design System**: Modern Midnight Drive Dark Mode + Glassmorphism + Google Fonts (`Outfit`)

---

## 📱 앱 구조 (Project Structure)

```
lib/
├── main.dart                          # App Entrypoint & MultiProvider 등록
├── models/
│   ├── user.dart                      # 계정 모델
│   ├── device.dart                    # Traccar 기기 모델
│   ├── place.dart                     # 카카오 장소 검색 모델
│   ├── trip.dart                      # 트립 경로 및 ETA 상태 모델
│   └── location_payload.dart          # Traccar 위치 패킷 & 로그 모델
├── services/
│   ├── api_service.dart               # ETA 서버 REST API 통신 (세션 쿠키 유지를 통한 로그인/트립 생성)
│   ├── traccar_service.dart           # Traccar /ingest 프로토콜 패킷 생성 및 HTTP 전송
│   ├── background_location_service.dart # 백그라운드 GPS 캡처 & 주기적 전송
│   └── storage_service.dart           # 설정, 세션 토큰, Device ID 보안 저장
├── providers/
│   ├── auth_provider.dart             # 로그인 / 회원가입 상태 관리
│   ├── device_provider.dart           # 계정별 Traccar Device ID 등록 및 동기화
│   ├── traccar_provider.dart          # 위치 전송 스위치, 수신 주기, 로그 상태
│   └── trip_provider.dart             # 목적지 검색, 트립 생성/종료, 소켓 실시간 동기화
├── screens/
│   ├── splash_screen.dart             # 초기 진입 애니메이션 & 인증 확인
│   ├── login_screen.dart              # 글래스모피즘 로그인 & 회원가입
│   ├── main_navigation_screen.dart    # 4개 탭 하단 네비게이션
│   ├── trip_dashboard_screen.dart     # 메인 트립 대시보드 및 시작/공유 카드
│   ├── traccar_status_screen.dart     # 📡 Traccar Client 전용 상태 및 로그 모니터
│   ├── active_trip_screen.dart        # 🗺️ 풀스크린 실시간 내비게이션 & 속도계
│   ├── create_trip_screen.dart        # 출발 확인 & 경로 프리뷰
│   ├── device_manage_screen.dart      # Traccar Device ID 추가/삭제 관리
│   └── settings_screen.dart           # 서버 URL 설정, 자동 추적 토글, 로그아웃
└── widgets/
    ├── glass_card.dart                # 글래스모피즘 컨테이너
    ├── speedometer.dart               # 실시간 원형 속도계
    ├── eta_progress_bar.dart          # ETA 진행률 및 도착 남은시간 바
    ├── interactive_map.dart           # flutter_map 기반 경로 및 마커
    └── place_search_sheet.dart        # 카카오 장소 검색 바텀 시트
```

---

## 🛠️ 실행 및 빌드 방법 (How to Run)

### 1. 의존성 설치
```bash
flutter pub get
```

### 2. 앱 실행 (디버그 모드)
```bash
# Android 기기 또는 에뮬레이터
flutter run -d android

# iOS 기기 또는 시뮬레이터
flutter run -d ios
```

### 3. 백엔드 서버 연동 설정
1. `../eta` Flask 백엔드 서버가 실행 중인지 확인합니다. (기본 `https://eta.viram.dev` 또는 로컬 `http://10.0.2.2:5000` / `http://localhost:5000`)
2. 앱의 **[설정] 탭 -> [서버 설정]** 에서 접속할 ETA 서버 URL을 입력 후 저장할 수 있습니다.
