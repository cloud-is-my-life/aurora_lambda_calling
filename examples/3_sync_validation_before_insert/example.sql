GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;

CREATE TABLE IF NOT EXISTS user_signups (
  id BIGINT PRIMARY KEY,
  email VARCHAR(255) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DROP TRIGGER IF EXISTS trg_user_signups_before_insert;

DELIMITER $$
CREATE TRIGGER trg_user_signups_before_insert
BEFORE INSERT ON user_signups
FOR EACH ROW
BEGIN
  SET @resp = lambda_sync(
    'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
    JSON_OBJECT(
      'event', 'signup_validate',
      'email', NEW.email
    )
  );

  SET @allow = JSON_UNQUOTE(JSON_EXTRACT(CAST(@resp AS JSON), '$.allow'));

  IF @allow <> 'true' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Signup blocked by Lambda validator';
  END IF;
END$$
DELIMITER ;

INSERT INTO user_signups (id, email) VALUES (3001, 'user@example.com');
