# ros2-docker-container

macOS / Windows / Linux 어디서나 동일하게 굴러가는 **얇은 ROS 2 개발 컨테이너**.
호스트의 `workspace/` 디렉터리를 그대로 마운트해서 평소 쓰던 IDE / 에디터로 코드를
편집하고, 컨테이너 안에서는 `colcon build` · `rviz2` · `gazebo` 같은 도구를 그대로
씁니다.

**컨테이너는 한 번 만들고 계속 씁니다** (`docker compose up -d` + `exec`). 매번
새로 만들어지지 않으니 컨테이너 안에서 `apt install` 한 거, 띄워놓은 `ros2 launch`,
띄워놓은 `rviz2` 같은 게 다 유지됩니다. 여러 터미널에서 동시에 진입해도 **같은
컨테이너**에 들어갑니다.

| 항목 | 기본값 |
|---|---|
| ROS 2 배포판 | **Jazzy Jalisco** (LTS, Ubuntu 24.04, 2029-05 EOL) |
| 베이스 이미지 | `osrf/ros:jazzy-desktop-full` (rviz2 포함) |
| 시뮬레이터 | Gazebo Harmonic (`ros-jazzy-ros-gz`) |
| 빌드 도구 | colcon, cmake, gcc, clang, gdb, ccache |
| 컨테이너 유저 | non-root `ros` (호스트 UID/GID와 자동 매칭) |
| 지원 아키텍처 | amd64 + arm64 (Apple Silicon 포함) |

---

## 빠른 시작

### 0. 사전 준비

| OS | 필요한 것 |
|---|---|
| **Windows 10/11** | Docker Desktop + WSL2 backend (Windows 10 22H2 이상). **별도 X 서버 불필요** — WSLg가 알아서 처리. |
| **macOS (Intel / Apple Silicon)** | Docker Desktop, XQuartz. **XQuartz 설정 한 번 필요** (아래 macOS 절 참고). |
| **Linux** | Docker Engine + Docker Compose v2. X11 데스크탑이면 그대로 동작. |
| **WSL2 (Linux from inside)** | 별도 X 서버 불필요 — `run.sh`가 WSLg를 자동 감지. |

### 1. 클론 & 환경 설정

```bash
git clone <this-repo> ros2-docker-container
cd ros2-docker-container
cp .env.example .env       # 필요시 ROS_DISTRO, UID 등 수정
```

### 2. 실행

**Windows (PowerShell):**
```powershell
.\scripts\run.ps1
# 첫 실행이면 자동으로 이미지 빌드 후 컨테이너 진입
```

**macOS / Linux / WSL2 (bash):**
```bash
./scripts/run.sh
```

컨테이너 안으로 들어가면 프롬프트가 `[ros2:jazzy] /workspace $`로 바뀝니다.
다음 명령으로 동작 확인:

```bash
ros2 doctor             # 환경 sanity check
ros2 run demo_nodes_cpp talker
# 다른 셸에서: ros2 run demo_nodes_cpp listener
rviz2                   # GUI 창이 호스트 데스크탑에 떠야 함
```

---

## 디렉터리 구조

```
ros2-docker-container/
├── Dockerfile                  # 이미지 정의
├── docker-compose.yml          # 베이스 compose
├── docker-compose.wslg.yml     # Windows/WSL2 GUI overlay
├── docker/
│   ├── entrypoint.sh           # ROS 환경 자동 source
│   ├── bashrc-extra.sh         # 컨테이너 내 alias / 프롬프트
│   └── colcon-aliases.sh       # cb/cbr/cbd/ct/src PATH wrapper
├── scripts/
│   ├── start.sh / start.ps1    # 백그라운드로 컨테이너 시작 (셸 진입 X)
│   ├── run.sh   / run.ps1      # start + 셸/명령 진입
│   ├── stop.sh  / stop.ps1     # 컨테이너 중지 + 삭제
│   └── build.sh / build.ps1    # 이미지 빌드
├── workspace/                  # ← 호스트와 컨테이너가 공유
│   ├── src/                    # 사용자 ROS 패키지 / git submodule
│   ├── build/                  # colcon 산출물 (gitignore됨)
│   ├── install/                # colcon 산출물 (gitignore됨)
│   └── log/                    # colcon 산출물 (gitignore됨)
├── .env.example
├── .gitignore
└── README.md
```

`workspace/`는 호스트와 컨테이너 양쪽에서 **그대로** 보입니다. 호스트에서 VSCode로
`workspace/src/my_pkg/src/foo.cpp`를 편집하고, 컨테이너에서 `cb` (= `colcon build
--symlink-install`) 치면 그게 그대로 빌드됩니다.

---

## `workspace/src/`에 ROS 패키지 / 서브모듈 두기

`workspace/src/` 안에는 **로컬 패키지든 git submodule이든 자유롭게** 둘 수 있습니다.
`.gitignore`는 `workspace/{build,install,log}` 만 제외하므로 `src/` 하위는 정상적으로
버전 관리됩니다.

### 새 ROS 패키지 만들기

```bash
./scripts/run.sh                                  # 컨테이너 진입
cd /workspace/src
ros2 pkg create --build-type ament_cmake my_pkg
cd /workspace && cb                               # colcon build alias
```

호스트의 `workspace/src/my_pkg/`에도 그대로 생긴 게 보입니다.

### 외부 ROS 패키지를 git submodule로 추가

```bash
# 호스트에서 실행 (컨테이너 밖)
cd ros2-docker-container
git submodule add https://github.com/ros-navigation/navigation2.git workspace/src/navigation2
git submodule update --init --recursive
```

다음에 그 위에서 작업할 때:

```bash
git submodule update --init --recursive        # 다른 머신에서 클론한 경우
./scripts/run.sh
# 컨테이너 안에서:
rosdep install --from-paths /workspace/src --ignore-src -r -y
cb
```

`workspace/src/navigation2`는 외부 저장소의 commit pin을 가리키는 submodule이라서
이 저장소 입장에서는 그냥 포인터입니다. `cb` 결과물은 `workspace/build/install/log` 로
빠지므로 git에 절대 묻어들어오지 않습니다.

---

## macOS — XQuartz 설정 (한 번만)

macOS는 X 서버가 기본 탑재되지 않습니다. XQuartz를 한 번만 설정해두면 그 다음부터는
`./scripts/run.sh`만 치면 됩니다.

```bash
# 1. XQuartz 설치
brew install --cask xquartz

# 2. 로그아웃 → 다시 로그인 (PATH/소켓 갱신을 위해 필수)

# 3. XQuartz 실행 후 메뉴에서 설정 한 곳 켜기
#    XQuartz → Preferences → Security
#      [v] Allow connections from network clients
#    → XQuartz 한 번 종료 후 재실행

# 4. 컨테이너 실행
./scripts/run.sh
# (run.sh가 자동으로 'xhost +localhost'를 호출함)
```

확인:

```bash
# 컨테이너 안
xeyes      # 두 눈알이 macOS 데스크탑에 떠야 함 (없으면: apt install x11-apps)
rviz2
```

**잘 안 뜨는 경우 체크리스트:**
- XQuartz가 실행 중인가? (메뉴바 상단에 X 아이콘)
- `Allow connections from network clients`가 체크되어 있나?
- 위 설정 변경 후 XQuartz를 **재시작**했나?
- `xhost +localhost`가 성공했나? (`run.sh` 출력 확인)
- Apple Silicon에서 Rosetta로 동작 중인 XQuartz라면, 최신 버전(2.8+)으로 업데이트.

---

## Windows / WSL2 — 자동, 추가 설정 없음

Docker Desktop + WSL2를 쓰면 **WSLg**가 X와 Wayland를 자동으로 제공합니다.
`docker-compose.wslg.yml`이 `/mnt/wslg`를 컨테이너에 마운트해주므로 GUI 앱이 그냥
뜹니다.

WSL2 터미널 안에서 직접 `./scripts/run.sh`를 부르는 경우에도 동일합니다 —
`run.sh`가 `/proc/sys/kernel/osrelease`로 WSL2를 감지하면 자동으로 WSLg overlay를
적용합니다.

**잘 안 뜨는 경우:**
- Windows 10이면 22H2 이상, Windows 11이면 거의 무조건 동작.
- `wsl --update` 로 WSL 커널 최신화.
- Docker Desktop **Settings → Resources → WSL Integration** 에서 사용 중인 distro가 켜져 있는지.

---

## Linux — 그대로 동작

`./scripts/run.sh`가 호스트의 `/tmp/.X11-unix` 소켓을 컨테이너에 마운트하고
`xhost +local:root`로 권한을 엽니다.

Wayland-only 환경(GNOME 최신 등)은 XWayland가 자동으로 X 클라이언트를 받아주므로
대개 그대로 동작합니다.

---

## 자주 쓰는 워크플로우

### 컨테이너 라이프사이클 (호스트에서)

| 명령 | 의미 |
|---|---|
| `./scripts/start.sh` (또는 `.\scripts\start.ps1`) | 컨테이너를 백그라운드로 띄움. 이미 떠있으면 no-op. **셸은 안 뜸.** |
| `./scripts/run.sh` (또는 `.\scripts\run.ps1`) | start + 셸(또는 명령) 진입. 가장 자주 쓰는 진입점. |
| `./scripts/run.sh rviz2` | 컨테이너 안에서 한 줄만 실행하고 종료. |
| `./scripts/stop.sh` (또는 `.\scripts\stop.ps1`) | 컨테이너 중지 + 삭제. named volume(`.ccache`, `.colcon`)과 `./workspace`는 보존. |
| `./scripts/build.sh` (또는 `.\scripts\build.ps1`) | 이미지만 다시 빌드. Dockerfile 수정 후. |

### 여러 터미널 / 여러 프로세스 — 같은 컨테이너

```bash
# 터미널 A
./scripts/run.sh                # bash 진입

# 터미널 B (다른 창)
./scripts/run.sh                # 같은 컨테이너에 bash 하나 더 뜸

# 터미널 C
./scripts/run.sh ros2 launch my_pkg bringup.launch.py   # 백그라운드 launch

# 터미널 D
./scripts/run.sh rviz2          # GUI
```

모두 **같은** `ros2-dev` 컨테이너 안에 있고, 같은 DDS 도메인을 공유하므로
`/topic` 목록이 자동으로 서로 보입니다. 컨테이너 안에서 직접 `tmux`를 띄워서
여러 pane을 써도 됩니다 (`./scripts/run.sh` 후 `tmux` 입력).

### 컨테이너 안에서 (별칭)

| 명령 | 의미 |
|---|---|
| `cb` | `colcon build --symlink-install` |
| `cbr` | Release 빌드 |
| `cbd` | Debug 빌드 |
| `ct` | `colcon test && colcon test-result --verbose` |
| `src` | `source /workspace/install/setup.bash` |
| `rosdep install --from-paths /workspace/src --ignore-src -r -y` | 의존성 자동 설치 |

### 컨테이너 안에서 설치한 거 유지하기

컨테이너는 `stop` 하기 전까지 살아있으므로 `apt install`, `pip install` 같은 건
그대로 유지됩니다. 다만 이미지 자체엔 박혀있지 않으므로, **다음에 누군가 이
저장소를 클론해서 새 컨테이너를 만들면** 그 패키지들은 없을 거예요. 영구히
깔고 싶으면 `Dockerfile`의 `apt-get install` 줄에 추가하고 `./scripts/build.sh`
로 이미지를 다시 만드세요.

### 완전 초기화

```bash
# 호스트에서
./scripts/stop.sh                # 컨테이너 삭제 (volume은 남김)
docker compose -f docker-compose.yml -f docker-compose.wslg.yml down -v   # ccache까지 다 날림
rm -rf workspace/build workspace/install workspace/log                    # 빌드 산출물 삭제
./scripts/build.sh --no-cache     # 이미지 깨끗하게 다시 빌드
./scripts/run.sh                  # 새 컨테이너로 시작
```

---

## 트러블슈팅

### 빌드 산출물이 호스트 OS / 아키텍처와 안 맞을 때

`workspace/build/`와 `workspace/install/`은 **arch-specific** 입니다. 다음 시나리오에서는
빌드를 처음부터 다시 해야 합니다:

- Apple Silicon (arm64)에서 빌드 → Linux 데스크탑(amd64)에서 같은 workspace 사용
- 반대 방향
- glibc 메이저 버전이 다른 호스트로 이동

해결:

```bash
# 호스트에서
rm -rf workspace/build workspace/install workspace/log
./scripts/run.sh
# 컨테이너 안에서
cb
```

### `permission denied` on bind-mounted files

호스트의 UID/GID가 컨테이너 유저와 안 맞을 때 발생합니다. Linux 사용자는 .env에
실제 값 명시:

```bash
echo "USER_UID=$(id -u)" >> .env
echo "USER_GID=$(id -g)" >> .env
./scripts/build.sh --no-cache    # 이미지를 새 UID로 다시 빌드
```

Docker Desktop (Win/Mac)은 파일시스템 매핑이 투명해서 기본 1000:1000으로 거의 다 됩니다.

### `Cannot connect to display` / GUI가 안 뜸

OS별 위 가이드 다시 확인. 빠른 진단:

```bash
./scripts/run.sh xeyes
# xeyes도 안 뜨면 X 서버 자체 문제. rviz2를 의심하기 전에 이것부터.
```

### `ros2: command not found`

`entrypoint.sh`에서 자동 source 하므로 보통 안 생기는 문제지만, 직접 `docker exec`로
들어왔다면:

```bash
source /opt/ros/${ROS_DISTRO}/setup.bash
source /workspace/install/setup.bash   # workspace 빌드가 있다면
```

### Gazebo가 검은 화면

```bash
export LIBGL_ALWAYS_SOFTWARE=1
gz sim
```

GPU 가속이 필요하면 호스트에 NVIDIA Container Toolkit 설치 후 compose에 `--gpus all`
추가 — 이 저장소는 의도적으로 GPU passthrough를 기본 비활성으로 둡니다.

---

## 환경 변수 (`.env`)

| 변수 | 기본값 | 설명 |
|---|---|---|
| `ROS_DISTRO` | `jazzy` | `humble`로 바꾸면 ROS 2 Humble (Ubuntu 22.04) 빌드 |
| `ROS_USER` | `ros` | 컨테이너 내 유저명 (Windows의 `USERNAME` 환경변수와 충돌하지 않도록 별도 이름 사용) |
| `USER_UID` / `USER_GID` | `1000` | 호스트 UID/GID에 맞추면 권한 깔끔 |
| `ROS_DOMAIN_ID` | `0` | DDS 도메인 ID. 동일 네트워크에 여러 ROS 2 시스템이 굴러갈 때 분리용 |
| `RMW_IMPLEMENTATION` | `rmw_fastrtps_cpp` | `rmw_cyclonedds_cpp`로 바꿔도 됨 (해당 RMW를 별도 apt 설치는 필요) |

---

## 라이선스 / 출처

베이스 이미지는 Open Robotics의 공식 `osrf/ros` 이미지를 그대로 씁니다. ROS 2 자체는
Apache-2.0. 이 저장소의 스크립트는 자유롭게 가져다 쓰세요.
