GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;

CREATE TABLE IF NOT EXISTS payments (
  payment_id BIGINT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  amount DECIMAL(10,2) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS integration_outbox (
  outbox_id BIGINT PRIMARY KEY AUTO_INCREMENT,
  topic VARCHAR(100) NOT NULL,
  payload JSON NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DROP TRIGGER IF EXISTS trg_payments_after_insert;
DROP TRIGGER IF EXISTS trg_outbox_after_insert;

DELIMITER $$
CREATE TRIGGER trg_payments_after_insert
AFTER INSERT ON payments
FOR EACH ROW
BEGIN
  INSERT INTO integration_outbox (topic, payload)
  VALUES (
    'payments.created',
    JSON_OBJECT(
      'event', 'payment_created',
      'payment_id', NEW.payment_id,
      'user_id', NEW.user_id,
      'amount', NEW.amount,
      'created_at', NEW.created_at
    )
  );
END$$

CREATE TRIGGER trg_outbox_after_insert
AFTER INSERT ON integration_outbox
FOR EACH ROW
BEGIN
  SELECT lambda_async(
    'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
    NEW.payload
  ) INTO @invoke_result;
END$$
DELIMITER ;

INSERT INTO payments (payment_id, user_id, amount) VALUES (5001, 77, 39000.00);
