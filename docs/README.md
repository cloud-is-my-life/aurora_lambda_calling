# Aurora MySQL에서 Lambda 함수 사용하기 — 리서치 팩

이 디렉토리는 블로그 작성용 레퍼런스/예제를 모아둔 작업 공간입니다.

## 파일 구성

- `01-aws-official-references.md`
  - AWS 공식 문서 중심의 링크 모음 + 각 문서를 언제 참고하면 좋은지 요약
- `02-end-to-end-setup.md`
  - Aurora MySQL → Lambda 연동을 실제로 구성하는 단계별 체크리스트
- `03-troubleshooting-observability.md`
  - 운영 관점 점검 항목(네트워크/IAM/모니터링/장애 대응)
- `04-blog-outline-ko.md`
  - 한국어 블로그 초안 구조(목차/핵심 메시지/데모 흐름)
- `05-serverless-vs-provisioned-ko.md`
  - 구축 방식 선택 가이드(Serverless v1/v2 vs Provisioned)
- `examples/`
  - IAM 정책, 신뢰 정책, AWS CLI 스크립트, SQL 호출 예제, Lambda 샘플 핸들러

## 권장 읽기 순서

1. `01-aws-official-references.md`
2. `02-end-to-end-setup.md`
3. `examples/` 파일들
4. `03-troubleshooting-observability.md`
5. `04-blog-outline-ko.md`
6. `05-serverless-vs-provisioned-ko.md`

## 범위

- 중심 주제: **Aurora MySQL에서 Lambda 함수 호출** (`lambda_sync`, `lambda_async`)
- 기준: AWS 공식 문서(`docs.aws.amazon.com`) 우선
- 비고: 공식 문서에서 명확히 정의되지 않은 내용은 추측하지 않고 "명시되지 않음"으로 표기
