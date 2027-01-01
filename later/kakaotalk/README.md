# 카카오톡 연결 (보류)

2027-01-01에 앱에서 뺐습니다. 만들어 둔 코드는 [kakao.patch](kakao.patch)에 그대로 있습니다.
조사 내용은 같은 날 기준이니, 다시 시작할 때 "먼저 확인할 것"부터 보세요.

## 결론

- 다시 한다면 **채널 챗봇 + 우체통 중계**를 추천합니다. 공식 기능이고, Mac을 인터넷에 열지 않아도 됩니다.
- 결과 알림만 필요하면 **나에게 보내기**가 가장 간단합니다.
- 카카오가 새 **봇스튜디오**를 예고했습니다. 열리면 그것부터 살펴보세요.

## 방식 비교

| 방식 | 대화 | 좋은 점 | 걸리는 점 |
|---|---|---|---|
| A. 채널 챗봇 + 공개 주소 | 양방향 | 공식. 코드가 이미 있음 | Mac으로 이어지는 고정 https 주소가 필요 |
| **B. 채널 챗봇 + 우체통 중계** | 양방향 | 공식. Mac을 열지 않음. Mac이 꺼져 있어도 메시지를 맡아 둠 | 중계 계정이 필요하고 대화가 그곳을 거침. 중계는 새로 만들어야 함 |
| C. 카카오톡 봇 API | 양방향, 단체방 | 공식. 게이트웨이(WebSocket)는 공개 주소가 필요 없음 | 제휴 심사. 질문·답변용 봇은 대상이 아님 |
| D. Mac 카카오톡 조작 | 양방향 | 채널·챗봇·심사가 필요 없음 | 비공식. 계정 제한 위험. 업데이트에 깨지기 쉬움 |
| E. 나에게 보내기 / PlayMCP | 보내기만 | 공식. 비교적 간단 | 카카오톡에서 일을 시킬 수 없음 |

뺀 것: 상담톡(공식 딜러사와 계약해야 함), 안드로이드 공기계 봇(계정 제재 여부를 확인하지 못함).

## A. 만들어 둔 방식

흐름: 카카오톡 채널 → 챗봇 스킬 → 공개 https 주소 → 이 Mac의 8791번 포트 → 봇

- 앱이 켜져 있는 동안만 `127.0.0.1:8791`에서 듣습니다. 서버 하나가 모든 봇을 맡습니다.
- 봇마다 32자리 비밀 경로가 있고, 앱에 보이는 8자리 번호를 처음 보낸 사람에게만 답합니다.
- 카카오는 5초 안에 답을 받아야 합니다. 그래서 "시작했습니다"를 먼저 보내고, 끝나면 Callback 주소로 답합니다. 이 주소는 5분 동안 한 번만 쓸 수 있습니다.
- 5분을 넘기거나 Callback이 없으면 사용자가 "결과"라고 보내 답을 받습니다.
- 답은 1,000자 말풍선 3개까지입니다. 파일은 이름만 알려 주고, 사진과 파일은 받지 못합니다.
- vault 변경은 카카오톡이 아니라 앱에서 "반영"을 눌러야 합니다.

시험한 것: 카카오 대신 임시 서버로 번호 연결, 답 받기, 늦은 답, 다른 사람 차단, 연결 끊기.
시험하지 못한 것: 실제 카카오톡, 실제 공개 주소, "스킬 주소 복사" 단추, 주소 입력 창.

### 되살리기

프로젝트 폴더에서 실행합니다.

```bash
patch -p1 < later/kakaotalk/kakao.patch
```

```bash
blood check && blood test && ./make-app.sh
```

그사이 코드가 많이 바뀌었으면 일부가 맞지 않아 `.rej` 파일이 남습니다. 그때는 그 부분만 손으로 옮기세요.
본체는 `kakao.blood`와 `kakao_tests.blood`이고, 나머지는 `bots.blood`, `main.blood`, `package.blood`, `package.lock`에 붙는 부분입니다.

### 사용자가 준비할 것

1. 카카오비즈니스에서 채널을, 챗봇 관리자센터에서 챗봇을 만들어 연결합니다. 채널의 자동응답과 채팅방 메뉴는 끕니다.
2. 공개 주소를 만듭니다. 예: Tailscale을 설치한 뒤 `tailscale funnel --bg 8791`. 끄기: `tailscale funnel --https=443 off`.
3. 봇 창에서 공개 주소를 넣고, 나온 주소를 챗봇의 스킬 URL에 넣습니다.
4. 블록에 스킬을 연결하고, 블록 상세 > 더보기(…)에서 Callback을 켠 뒤 배포합니다.
5. 실제 채널 채팅방에서 8자리 번호를 보냅니다. 봇테스트는 다른 사용자로 잡힙니다.

## B. 우체통 중계 (설계만, 만들지 않음)

- 카카오가 중계 서버에 메시지를 넣으면 Mac이 밖으로 나가 가져오고, 답은 Callback 주소로 직접 보냅니다.
- A의 `hear_kakao`와 `answer_kakao`를 거의 그대로 쓸 수 있습니다. `open_kakao`의 서버 대신 가져오는 반복문이 필요합니다.
- 중계는 5초 안에 `useCallback` 답을 대신 보내야 합니다.
- Cloudflare Workers 무료 한도는 하루 요청 10만 건입니다. 2초마다 확인하면 약 4만 3천 건입니다.
- 임시 터널(trycloudflare)은 켤 때마다 주소가 바뀌어 스킬 URL로 쓸 수 없습니다.
- 중계에는 메시지를 오래 남기지 말고, Mac과 중계 사이에도 비밀 값이 필요합니다.

## C. 카카오톡 봇 API

- 2027년 1월 24일부터 새 제휴 신청을 받지 않습니다. 제공처는 봇스튜디오로 바뀌며, 여는 날은 아직 발표되지 않았습니다.
- 단체 채팅방용입니다. 고객 상담, 질문·답변, 단순 홍보 봇은 대상이 아닙니다. 나와의 채팅은 지원하지 않습니다.
- 개인이 신청할 수 있는지, 모든 메시지를 받는지 부를 때만 받는지는 문서에 없습니다.

## D. Mac 카카오톡 조작

- kmsg: 손쉬운 사용 권한으로 화면의 카카오톡을 읽고 씁니다.
- kakaocli: Mac에 저장된 대화를 읽고, 보낼 때는 화면을 조작합니다. 나와의 채팅을 지원하고 전체 디스크 접근 권한이 필요합니다. macOS 27.2.1에서 대화를 읽지 못한다는 신고가 있습니다.
- 카카오 정책은 허용하지 않은 프로그램의 사용을 금지하고, 위반하면 카카오톡 전체 이용을 제한할 수 있습니다. 화면 조작까지 해당하는지는 분명하지 않습니다.
- 둘 다 설치하거나 실행해 보지 않았습니다.

## E. 보내기만

- 나에게 보내기 REST API: 카카오 로그인과 `talk_message` 동의가 필요합니다. 하루 한도와 알림이 울리는지는 확인하지 못했습니다.
- PlayMCP: 나와의 채팅방에 글을 보내는 도구가 있습니다. 대화를 읽는 공식 도구는 찾지 못했습니다.
- 채널 웹훅은 채널 추가와 차단만 알려 주고, 메시지 내용은 주지 않습니다.

## 먼저 확인할 것

- [ ] 봇스튜디오가 열렸는지, 개인도 쓸 수 있는지
- [ ] Callback에 "AI 챗봇 전환" 신청이 필요한지. 메뉴가 없다는 이용자 글이 있고, 공식 안내에는 그런 조건이 없습니다.
- [ ] 폴백 블록에 스킬을 연결할 수 있는지
- [ ] 사업자 인증 없는 채널로 챗봇과 스킬을 쓸 수 있는지
- [ ] 요금. 고객센터 안내로는 일반 채팅은 무료이고, 먼저 말을 거는 Event API는 건당 15원(부가세 별도)입니다.

## 출처

- 챗봇: [Callback](https://kakaobusiness.gitbook.io/main/tool/chatbot/skill_guide/ai_chatbot_callback_guide), [스킬 만들기](https://kakaobusiness.gitbook.io/main/tool/chatbot/skill_guide/make_skill), [응답 형식](https://kakaobusiness.gitbook.io/main/tool/chatbot/skill_guide/answer_json_format), [채널 연결](https://kakaobusiness.gitbook.io/main/tool/chatbot/tutorial/make_chatbot/tutorial_1), [AI 챗봇 메뉴 문의](https://devtalk.kakao.com/t/ai-ai/150174), [고객센터](https://cs.kakao.com/helps?service=169&category=582&locale=ko)
- 봇 API: [안내](https://developers.kakao.com/docs/ko/bot/common), [게이트웨이](https://developers.kakao.com/docs/ko/bot/gateway), [신청 중단 공지](https://devtalk.kakao.com/t/api/153627)
- 보내기: [나에게 보내기](https://developers.kakao.com/docs/ko/kakaotalk-message/rest-api), [PlayMCP 비교 글](https://www.ssdnodes.com/learn/lang/ko/kakaotalk-mcp-servers-official-vs-unofficial), [채널 웹훅](https://developers.kakao.com/docs/ko/kakaotalk-channel/callback)
- 비공식: [kmsg](https://github.com/channprj/kmsg), [kakaocli](https://github.com/silver-flight-group/kakaocli), [카카오톡 금지 행위](https://talksafety.kakao.com/policy/stability/abnormalusage)
- 주소와 중계: [Tailscale Funnel](https://tailscale.com/kb/1223/funnel), [Workers 한도](https://developers.cloudflare.com/workers/platform/limits/), [임시 터널](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/do-more-with-tunnels/trycloudflare/)
