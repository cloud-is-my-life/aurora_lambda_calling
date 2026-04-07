GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;

SELECT lambda_sync(
  'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
  '{"op":"healthcheck"}'
);

SELECT lambda_async(
  'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
  '{"event":"order_created","order_id":1001}'
);

CREATE TABLE IF NOT EXISTS orders (
  id BIGINT PRIMARY KEY,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DROP TRIGGER IF EXISTS trg_orders_after_insert;

DELIMITER $$
CREATE TRIGGER trg_orders_after_insert
AFTER INSERT ON orders
FOR EACH ROW
BEGIN
  SELECT lambda_async(
    'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
    JSON_OBJECT('event', 'order_created', 'order_id', NEW.id)
  ) INTO @invoke_result;
END$$
DELIMITER ;

INSERT INTO orders (id) VALUES (1001);
