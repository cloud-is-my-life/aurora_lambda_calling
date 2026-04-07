GRANT AWS_LAMBDA_ACCESS TO 'app_user'@'%';
SET ROLE AWS_LAMBDA_ACCESS;

CREATE TABLE IF NOT EXISTS inventory (
  sku VARCHAR(50) PRIMARY KEY,
  qty INT NOT NULL,
  threshold_qty INT NOT NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

DROP TRIGGER IF EXISTS trg_inventory_after_update;

DELIMITER $$
CREATE TRIGGER trg_inventory_after_update
AFTER UPDATE ON inventory
FOR EACH ROW
BEGIN
  IF NEW.qty < NEW.threshold_qty AND OLD.qty >= OLD.threshold_qty THEN
    SELECT lambda_async(
      'arn:aws:lambda:ap-northeast-2:123456789012:function:my-function',
      JSON_OBJECT(
        'event', 'inventory_low_stock',
        'sku', NEW.sku,
        'old_qty', OLD.qty,
        'new_qty', NEW.qty,
        'threshold_qty', NEW.threshold_qty,
        'updated_at', NEW.updated_at
      )
    ) INTO @invoke_result;
  END IF;
END$$
DELIMITER ;

INSERT INTO inventory (sku, qty, threshold_qty) VALUES ('SKU-ABC', 20, 10);
UPDATE inventory SET qty = 8 WHERE sku = 'SKU-ABC';
