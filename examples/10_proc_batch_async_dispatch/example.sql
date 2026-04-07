GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;

CREATE TABLE IF NOT EXISTS order_dispatch_queue (
  order_id BIGINT PRIMARY KEY,
  amount DECIMAL(10,2) NOT NULL,
  dispatch_status VARCHAR(20) NOT NULL DEFAULT 'READY',
  queued_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  dispatched_at TIMESTAMP NULL
);

DROP PROCEDURE IF EXISTS sp_dispatch_ready_orders;

DELIMITER $$
CREATE PROCEDURE sp_dispatch_ready_orders(IN p_limit INT)
BEGIN
  DECLARE v_done INT DEFAULT 0;
  DECLARE v_order_id BIGINT;
  DECLARE v_amount DECIMAL(10,2);
  DECLARE v_cnt INT DEFAULT 0;

  DECLARE cur CURSOR FOR
    SELECT order_id, amount
    FROM order_dispatch_queue
    WHERE dispatch_status = 'READY'
    ORDER BY queued_at;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

  OPEN cur;

  read_loop: LOOP
    FETCH cur INTO v_order_id, v_amount;

    IF v_done = 1 THEN
      LEAVE read_loop;
    END IF;

    IF v_cnt >= p_limit THEN
      LEAVE read_loop;
    END IF;

    SELECT lambda_async(
      'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
      JSON_OBJECT(
        'event', 'dispatch_order_proc',
        'order_id', v_order_id,
        'amount', v_amount
      )
    ) INTO @invoke_result;

    UPDATE order_dispatch_queue
    SET dispatch_status = 'SENT',
        dispatched_at = CURRENT_TIMESTAMP
    WHERE order_id = v_order_id;

    SET v_cnt = v_cnt + 1;
  END LOOP;

  CLOSE cur;

  SELECT v_cnt AS dispatched_count;
END$$
DELIMITER ;

INSERT INTO order_dispatch_queue (order_id, amount) VALUES
  (10001, 8900.00),
  (10002, 12900.00),
  (10003, 15900.00);

CALL sp_dispatch_ready_orders(2);

SELECT order_id, dispatch_status, dispatched_at
FROM order_dispatch_queue
ORDER BY order_id;
