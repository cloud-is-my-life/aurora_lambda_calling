-- ============================================================
-- AWS Lambda 호출 권한 설정
-- 목적: app_user가 MySQL에서 직접 AWS Lambda 함수를 호출할 수 있도록
--       필요한 권한을 부여하고 현재 세션에서 활성화한다.
-- 대상 DB: Amazon Aurora MySQL / RDS MySQL
-- ============================================================

-- AWS_LAMBDA_ACCESS 권한을 app_user에게 부여
-- - AWS_LAMBDA_ACCESS: lambda_sync(), lambda_async() 함수 사용에 필요한 동적 권한(Dynamic Privilege)
-- - 'app_user'@'%': 어떤 호스트에서 접속한 app_user에게도 적용 ('%' = 모든 호스트 허용)
-- - 이 설정은 DB에 영구적으로 저장되며, 이후 접속에도 유지된다.
GRANT AWS_LAMBDA_ACCESS TO 'admin'@'%';

-- 현재 세션에서 AWS_LAMBDA_ACCESS 역할을 즉시 활성화
-- - MySQL 8.0+에서는 GRANT 후에도 역할이 자동 활성화되지 않을 수 있으므로
--   SET ROLE로 명시적으로 활성화해야 Lambda 호출이 가능하다.
-- - 이 설정은 현재 세션에만 적용되며, 재접속 시 초기화된다.
--   (영구 적용이 필요하면 SET DEFAULT ROLE AWS_LAMBDA_ACCESS TO 'app_user'@'%'; 사용)
SET ROLE AWS_LAMBDA_ACCESS;
