GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;

CREATE TABLE IF NOT EXISTS user_signups_proc (
  user_id BIGINT PRIMARY KEY,
  email VARCHAR(255) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DROP PROCEDURE IF EXISTS sp_validate_signup_sync;
DROP PROCEDURE IF EXISTS sp_insert_signup_checked;

DELIMITER $$
CREATE PROCEDURE sp_validate_signup_sync(
  IN p_email VARCHAR(255),
  OUT p_allow TINYINT,
  OUT p_reason VARCHAR(50)
)
BEGIN
  SET @resp = lambda_sync(
    'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
    JSON_OBJECT(
      'event', 'signup_validate_proc',
      'email', p_email
    )
  );

  SET @allow_raw = JSON_UNQUOTE(JSON_EXTRACT(CAST(@resp AS JSON), '$.allow'));
  SET @reason_raw = JSON_UNQUOTE(JSON_EXTRACT(CAST(@resp AS JSON), '$.reason'));

  IF @allow_raw = 'true' THEN
    SET p_allow = 1;
  ELSE
    SET p_allow = 0;
  END IF;

  SET p_reason = COALESCE(@reason_raw, 'unknown');
END$$

CREATE PROCEDURE sp_insert_signup_checked(
  IN p_user_id BIGINT,
  IN p_email VARCHAR(255)
)
BEGIN
  DECLARE v_allow TINYINT DEFAULT 0;
  DECLARE v_reason VARCHAR(50) DEFAULT 'unknown';

  CALL sp_validate_signup_sync(p_email, v_allow, v_reason);

  IF v_allow = 1 THEN
    INSERT INTO user_signups_proc (user_id, email)
    VALUES (p_user_id, p_email);
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Signup blocked by policy';
  END IF;
END$$
DELIMITER ;

CALL sp_insert_signup_checked(9001, 'user@example.com');
