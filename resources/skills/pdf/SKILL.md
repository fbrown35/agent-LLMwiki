---
description: PDF를 만들거나 합치고 나누고 글을 뽑을 때
---

# pdf

파이썬 스크립트를 만들어 `python 파일.py`로 실행합니다. 라이브러리는 이미 설치되어 있으니 설치하지 않습니다.

- 만들기: `reportlab`의 platypus(`SimpleDocTemplate`, `Paragraph`, `Table`). 한글은 `UnicodeCIDFont('HYSMyeongJo-Medium')`나 `HYGothic-Medium`을 먼저 등록합니다. 그러지 않으면 네모로 나옵니다.
- 합치기, 나누기, 돌리기, 쪽 뽑기: `pypdf`.
- 글 뽑기: `markitdown 파일.pdf`. 글이 거의 안 나오면 스캔본이므로 그렇게 알립니다.
- 쪽 번호를 넣고, 표가 쪽을 넘으면 머리 행을 반복합니다(`repeatRows=1`).

## 마치기 전에

- 결과물을 `out/`에 두고, 다시 열어 빈 곳, 깨진 글자, 잘린 표가 없는지 확인합니다.
- 확인하지 않은 것은 했다고 말하지 않습니다.
