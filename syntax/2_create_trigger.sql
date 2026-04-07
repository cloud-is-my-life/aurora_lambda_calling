-- ============================================================
-- 회원가입 INSERT 전 Lambda 검증 트리거
-- 목적: user_signups 테이블에 데이터가 INSERT되기 전,
--       AWS Lambda를 동기 호출하여 이메일 유효성 등을 검증한다.
--       Lambda가 비허용 응답을 반환하면 INSERT를 차단한다.
-- 실행 시점: BEFORE INSERT (INSERT 쿼리 실행 전)
-- ============================================================

-- 동일한 이름의 트리거가 이미 존재할 경우 삭제 (재실행 시 중복 오류 방지)
DROP TRIGGER IF EXISTS trg_user_signups_before_insert;

-- MySQL에서 트리거/프로시저 내부의 ';'와 구문 구분자가 충돌하지 않도록
-- 구분자를 '$$'로 임시 변경
DELIMITER $$

CREATE TRIGGER trg_user_signups_before_insert
BEFORE INSERT ON user_signups  -- user_signups 테이블 INSERT 직전에 실행
FOR EACH ROW                   -- INSERT되는 각 행마다 개별 실행
BEGIN
  -- AWS Lambda 함수를 동기(sync) 방식으로 호출하고 응답을 @resp에 저장
  -- lambda_sync(): 응답이 올 때까지 대기 (INSERT가 블로킹됨)
  -- ARN: ap-northeast-2 리전의 sync-validation-before-insert 함수
  -- 페이로드: 이벤트 타입과 신규 삽입될 이메일(NEW.email)을 JSON으로 전달
  SET @resp = lambda_sync(
    'arn:aws:lambda:ap-northeast-2:156041424727:function:sync-validation-before-insert',
    JSON_OBJECT(
      'event', 'signup_validate',  -- Lambda 측에서 이벤트 종류를 식별하는 키
      'email', NEW.email           -- 삽입 예정인 행의 email 값 (NEW = 삽입될 행)
    )
  );

  -- Lambda 응답(JSON 문자열)에서 'allow' 필드 값을 추출
  -- CAST(@resp AS JSON): 응답 문자열을 JSON 타입으로 변환
  -- JSON_EXTRACT(..., '$.allow'): 최상위 'allow' 키의 값 추출
  -- JSON_UNQUOTE(...): JSON 문자열의 따옴표 제거 → 순수 문자열로 변환 (예: "true" → true)
  SET @allow = JSON_UNQUOTE(JSON_EXTRACT(CAST(@resp AS JSON), '$.allow'));

  -- Lambda가 허용하지 않은 경우 INSERT를 강제로 중단
  -- SIGNAL SQLSTATE '45000': 사용자 정의 에러를 발생시켜 트랜잭션을 롤백
  -- MESSAGE_TEXT: 클라이언트에 전달되는 에러 메시지
  IF @allow <> 'true' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Signup blocked by Lambda validator';
  END IF;
END$$

-- 구분자를 원래 값(';')으로 복원
DELIMITER ;

