GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;

CREATE TABLE IF NOT EXISTS order_payments (
  id BIGINT PRIMARY KEY,
  status VARCHAR(20) NOT NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

DROP TRIGGER IF EXISTS trg_order_payments_after_update;

DELIMITER $$
CREATE TRIGGER trg_order_payments_after_update
AFTER UPDATE ON order_payments
FOR EACH ROW
BEGIN
  IF NEW.status = 'PAID' AND OLD.status <> 'PAID' THEN
    SELECT lambda_async(
      'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
      JSON_OBJECT(
        'event', 'payment_confirmed',
        'order_id', NEW.id,
        'old_status', OLD.status,
        'new_status', NEW.status,
        'updated_at', NEW.updated_at
      )
    ) INTO @invoke_result;
  END IF;
END$$
DELIMITER ;

INSERT INTO order_payments (id, status) VALUES (2001, 'PENDING');
UPDATE order_payments SET status = 'PAID' WHERE id = 2001;
