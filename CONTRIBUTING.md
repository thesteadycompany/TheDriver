# 기여 가이드

## 변경 준비

- 실행 환경과 패키지 구성은 [README](README.md), 코드 작성 규칙은 [AGENTS.md](AGENTS.md)를 참고하세요.
- 작업 계획과 진행 상황은 이슈에서 관리하세요. 사용법이나 개발 규칙이 달라지면 해당 문서를 같은 변경에서 갱신하세요.
- 변경한 패키지의 [테스트](README.md#테스트)를 실행하세요. 앱 동작이 바뀌면 [Debug 빌드](README.md#빌드-및-실행) 후 해당 흐름을 확인하세요.

## 커밋 메시지

한 커밋에 하나의 논리적 변경을 담고, 제목은 `<Verb> <Target>` 형식의 영어 명령문으로 작성하세요.

- 대문자로 시작하는 동사를 사용하고 제목을 72자 이내로 유지하세요.
- `feat:`, `fix:` 같은 접두사와 끝 마침표는 생략하세요.

```text
Add Android device picker tests
Fix AppCenter launch on a booted emulator
Update the macOS setup guide
```

## 리뷰 요청

변경한 동작과 이유, 실행한 검증과 결과를 적어 주세요. 기기 제어나 로그 수집을 수정했다면 확인한 플랫폼과 재현 절차를 함께 남겨 주세요.
