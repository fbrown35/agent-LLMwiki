# agent-LLMwiki (Vault Viewer)

마크다운 폴더를 vault로 열어 노트와 그래프 맵으로 보여 주고, 봇이 그 위키를 관리하게 하는 데스크톱 앱입니다. [Blood](https://github.com/anomalyco/blood) 0.0.30으로 만들었습니다.

- 노트 보기, `[[링크]]`, 그래프 맵, 마지막 위치 기억, 라이트 모드와 다크 모드
- 봇이 노트를 쓰고 다른 AI가 검사한 뒤, 사용자가 확인한 내용만 vault에 반영
- Claude Code, Codex, Antigravity, Grok Build가 연 폴더를 작업 폴더로 쓰고 있으면 왼쪽에 표시 (윈도우에서는 Antigravity 제외)
- Claude Code와 Codex는 구독 로그인으로, Claude API와 OpenAI 호환 API는 키로 연결
- 봇마다 창, 역할, 아이콘, AI, 스킬, 텔레그램 연결 (API로 연결한 봇은 마크다운만 읽고 쓰며 명령, 웹, MCP는 쓰지 않음)
- 대화창에서 봇의 생각(AI가 주는 요약)과 작업 과정을 실시간으로 보고, 지난 답의 과정도 펼쳐 보기
- 일하는 동안 보낸 말은 대기열에 쌓이고, 빈 입력창에는 이어서 할 만한 일을 흐리게 제안 (Tab으로 넣기)
- 봇이 만든 파일을 대화에서 바로 열거나, 폴더에서 보거나, 다른 곳에 저장 (단체 대화에서도)
- 음성 입력과 음성 명령 (맥)
- 봇마다 기억과 스스로 만든 스킬을 쌓음
- 반복 작업 (앱이 켜져 있을 때). 대화창에 "반복 작업"이나 "일정"이라고 하면 목록이 나오고, 눌러서 시간을 바꿈. "매일 9시에 뉴스 정리"처럼 때로 시작하는 말은 바로, "위 내용을 반복 작업으로 만들어줘" 같은 말은 봇이 알아듣고 목록에 넣음
- 봇이 대화를 보고 필요한 스킬과 MCP를 여러 저장소(skills.sh에 있는 GitHub 저장소, 알려 준 GitHub 저장소, 공식 MCP 목록, npm)에서 찾아옴. 내용을 보고 허락한 것만 쓰고, 언제든 지울 수 있음
- 같은 폴더의 봇끼리 일을 부탁하고, 단체 대화에서 @이름으로 불러 함께 답함
- 봇 복제 (대화, 텔레그램 연결, MCP 허락은 옮기지 않음)

## 설치

[Releases](../../releases)에서 받습니다.

| | 파일 | 필요한 것 |
|---|---|---|
| macOS (Apple Silicon) | `VaultViewer-mac-arm64.dmg` | M1 이후의 맥, macOS 15 이상 |
| macOS (인텔) | `VaultViewer-mac-x64.dmg` | 인텔 맥, macOS 15 이상 |
| Windows | `VaultViewer-windows-x64-setup.exe` | 64비트 Windows 10 2004 이상 |

모두 개발자 인증서로 서명하지 않아 처음 열 때 경고가 나옵니다.

- macOS: 앱을 응용 프로그램 폴더로 옮겨 한 번 연 다음, 시스템 설정 > 개인정보 보호 및 보안에서 "그래도 열기"를 누릅니다.
- Windows: "Windows의 PC 보호" 창에서 추가 정보 > 실행을 누릅니다.

AI 기능에는 [Claude Code](https://code.claude.com/docs/en/setup)나 [Codex](https://github.com/openai/codex) 또는 API 키가, 봇의 문서 도구에는 [uv](https://docs.astral.sh/uv/)가 필요합니다.

## Windows에서 다른 점

Blood의 Windows 지원은 아직 실험 단계입니다.

- 음성 입력이 없습니다.
- 봇이 MCP 서버를 쓰지 않습니다. 남이 만든 프로그램을 가둘 방법이 없기 때문입니다.
- 같은 이유로 Claude 봇은 명령을 실행하지 않습니다. Word, Excel 같은 문서는 Codex 봇으로 만듭니다.
- 봇 아이콘으로 HEIC와 WebP 그림은 쓸 수 없습니다.

## 직접 빌드

```sh
blood check && blood test
./make-app.sh dmg        # macOS
ARCH=x64 ./make-app.sh dmg   # 인텔 맥용
mac/check.sh arm64       # 설치 파일을 열어 시험 (인텔 맥에서는 x64)
```

```powershell
windows\build.ps1        # Windows
windows\check.ps1        # 설치해서 시험
```

`later/kakaotalk`에는 지금은 뺀 카카오톡 연결이 정리되어 있습니다.

## 라이선스

[MIT](LICENSE). 단, `resources/llm-wiki.md`는 Andrej Karpathy가 쓴 글이라 이 라이선스에 들어가지 않으며, 권리는 원저자에게 있습니다.
