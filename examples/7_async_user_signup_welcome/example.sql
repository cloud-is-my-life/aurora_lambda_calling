GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;

CREATE TABLE IF NOT EXISTS users (
  user_id BIGINT PRIMARY KEY,
  email VARCHAR(255) NOT NULL,
  locale VARCHAR(10) NOT NULL DEFAULT 'ko-KR',
  marketing_opt_in TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DROP TRIGGER IF EXISTS trg_users_after_insert;

DELIMITER $$
CREATE TRIGGER trg_users_after_insert
AFTER INSERT ON users
FOR EACH ROW
BEGIN
  IF NEW.marketing_opt_in = 1 THEN
    SELECT lambda_async(
      'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
      JSON_OBJECT(
        'event', 'user_signed_up',
        'user_id', NEW.user_id,
        'email', NEW.email,
        'locale', NEW.locale,
        'created_at', NEW.created_at
      )
    ) INTO @invoke_result;
  END IF;
END$$
DELIMITER ;

INSERT INTO users (user_id, email, locale, marketing_opt_in)
VALUES (7001, 'hello@example.com', 'ko-KR', 1);
