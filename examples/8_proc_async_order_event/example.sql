GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;

CREATE TABLE IF NOT EXISTS orders_proc (
  order_id BIGINT PRIMARY KEY,
  amount DECIMAL(10,2) NOT NULL,
  channel VARCHAR(30) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DROP PROCEDURE IF EXISTS sp_emit_order_created_async;

DELIMITER $$
CREATE PROCEDURE sp_emit_order_created_async(
  IN p_order_id BIGINT,
  IN p_amount DECIMAL(10,2),
  IN p_channel VARCHAR(30)
)
BEGIN
  SELECT lambda_async(
    'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
    JSON_OBJECT(
      'event', 'order_created_proc',
      'order_id', p_order_id,
      'amount', p_amount,
      'channel', p_channel
    )
  ) INTO @invoke_result;
END$$
DELIMITER ;

INSERT INTO orders_proc (order_id, amount, channel)
VALUES (8001, 21900.00, 'web');

CALL sp_emit_order_created_async(8001, 21900.00, 'web');

SELECT @invoke_result AS invoke_result;
