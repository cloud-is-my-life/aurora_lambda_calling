GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;

CREATE TABLE IF NOT EXISTS user_profiles (
  user_id BIGINT PRIMARY KEY,
  nickname VARCHAR(100) NOT NULL,
  phone VARCHAR(30) NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

DROP TRIGGER IF EXISTS trg_user_profiles_after_update;

DELIMITER $$
CREATE TRIGGER trg_user_profiles_after_update
AFTER UPDATE ON user_profiles
FOR EACH ROW
BEGIN
  SELECT lambda_async(
    'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
    JSON_OBJECT(
      'event', 'user_profile_updated',
      'user_id', NEW.user_id,
      'old_nickname', OLD.nickname,
      'new_nickname', NEW.nickname,
      'old_phone', OLD.phone,
      'new_phone', NEW.phone,
      'updated_at', NEW.updated_at
    )
  ) INTO @invoke_result;
END$$
DELIMITER ;

INSERT INTO user_profiles (user_id, nickname, phone) VALUES (4001, 'neo', '010-1111-2222');
UPDATE user_profiles SET nickname = 'neo_prime', phone = '010-9999-0000' WHERE user_id = 4001;
