-- Синтетические данные за 2025 год. Скрипт выполняется один раз.
BEGIN;

INSERT INTO categories (category_id, category_name) VALUES
    (1, 'Визитки'),
    (2, 'Баннеры'),
    (3, 'Кружки'),
    (4, 'Футболки'),
    (5, 'Наклейки'),
    (6, 'Календари'),
    (7, 'Блокноты'),
    (8, 'Плакаты'),
    (9, 'Буклеты'),
    (10, 'Корпоративные наборы');

INSERT INTO customers (customer_id, customer_name, email, segment, registered_at)
SELECT
    id,
    'Клиент ' || id,
    'client' || id || '@example.test',
    CASE WHEN id % 3 = 0 THEN 'individual' ELSE 'business' END,
    DATE '2024-01-01' + id
FROM generate_series(1, 150) AS id;

INSERT INTO products (product_id, category_id, product_name, price) VALUES
    (1, 1, 'Изделие 1', 4.00),
    (2, 1, 'Изделие 2', 4.60),
    (3, 1, 'Изделие 3', 5.20),
    (4, 1, 'Изделие 4', 5.80),
    (5, 1, 'Изделие 5', 6.40),
    (6, 1, 'Изделие 6', 7.00),
    (7, 2, 'Изделие 7', 85.00),
    (8, 2, 'Изделие 8', 97.75),
    (9, 2, 'Изделие 9', 110.50),
    (10, 2, 'Изделие 10', 123.25),
    (11, 2, 'Изделие 11', 136.00),
    (12, 2, 'Изделие 12', 148.75),
    (13, 3, 'Изделие 13', 320.00),
    (14, 3, 'Изделие 14', 368.00),
    (15, 3, 'Изделие 15', 416.00),
    (16, 3, 'Изделие 16', 464.00),
    (17, 3, 'Изделие 17', 512.00),
    (18, 3, 'Изделие 18', 560.00),
    (19, 4, 'Изделие 19', 650.00),
    (20, 4, 'Изделие 20', 747.50),
    (21, 4, 'Изделие 21', 845.00),
    (22, 4, 'Изделие 22', 942.50),
    (23, 4, 'Изделие 23', 1040.00),
    (24, 4, 'Изделие 24', 1137.50),
    (25, 5, 'Изделие 25', 12.00),
    (26, 5, 'Изделие 26', 13.80),
    (27, 5, 'Изделие 27', 15.60),
    (28, 5, 'Изделие 28', 17.40),
    (29, 5, 'Изделие 29', 19.20),
    (30, 5, 'Изделие 30', 21.00),
    (31, 6, 'Изделие 31', 280.00),
    (32, 6, 'Изделие 32', 322.00),
    (33, 6, 'Изделие 33', 364.00),
    (34, 6, 'Изделие 34', 406.00),
    (35, 6, 'Изделие 35', 448.00),
    (36, 6, 'Изделие 36', 490.00),
    (37, 7, 'Изделие 37', 180.00),
    (38, 7, 'Изделие 38', 207.00),
    (39, 7, 'Изделие 39', 234.00),
    (40, 7, 'Изделие 40', 261.00),
    (41, 7, 'Изделие 41', 288.00),
    (42, 7, 'Изделие 42', 315.00),
    (43, 8, 'Изделие 43', 90.00),
    (44, 8, 'Изделие 44', 103.50),
    (45, 8, 'Изделие 45', 117.00),
    (46, 8, 'Изделие 46', 130.50),
    (47, 8, 'Изделие 47', 144.00),
    (48, 8, 'Изделие 48', 157.50),
    (49, 9, 'Изделие 49', 25.00),
    (50, 9, 'Изделие 50', 28.75),
    (51, 9, 'Изделие 51', 32.50),
    (52, 9, 'Изделие 52', 36.25),
    (53, 9, 'Изделие 53', 40.00),
    (54, 9, 'Изделие 54', 43.75),
    (55, 10, 'Изделие 55', 1700.00),
    (56, 10, 'Изделие 56', 1955.00),
    (57, 10, 'Изделие 57', 2210.00),
    (58, 10, 'Изделие 58', 2465.00),
    (59, 10, 'Изделие 59', 2720.00),
    (60, 10, 'Изделие 60', 2975.00);

-- 120 клиентов размещают заказы, остальные 30 — без заказов.
-- Каждый пятый заказ приходится на декабрь.
WITH dates AS (
    SELECT
        id,
        CASE
            WHEN id % 5 = 0 THEN DATE '2025-12-01' + id % 31
            ELSE DATE '2025-01-01' + (id * 47 + id / 11) % 365
        END AS order_date
    FROM generate_series(1, 500) AS id
)
INSERT INTO orders (order_id, customer_id, order_date, due_date, status)
SELECT
    id,
    CASE WHEN id <= 120 THEN id ELSE 1 + (id * 37) % 100 END,
    order_date,
    order_date + 7,
    CASE
        WHEN id % 20 = 0 THEN 'cancelled'
        WHEN id % 17 = 0 THEN 'processing'
        ELSE 'completed'
    END
FROM dates;

-- По три товара на заказ. Для бизнеса — больше тираж и скидка 10%.
-- Формула product_id выбирает три разных товара из 60.
WITH positions AS (
    SELECT
        orders.order_id,
        1 + (
            orders.order_id * 7 + position * 19
            + CASE WHEN EXTRACT(MONTH FROM orders.order_date) = 12 THEN 41 ELSE 0 END
        ) % 60 AS product_id,
        CASE
            WHEN customers.segment = 'business'
                THEN 20 + (orders.order_id * 13 + position * 7) % 180
            ELSE 1 + (orders.order_id + position * 3) % 20
        END AS quantity,
        CASE WHEN customers.segment = 'business' THEN 0.10 ELSE 0 END AS discount
    FROM orders
    JOIN customers ON orders.customer_id = customers.customer_id
    CROSS JOIN generate_series(0, 2) AS position
)
INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount)
SELECT
    positions.order_id,
    positions.product_id,
    positions.quantity,
    products.price,
    positions.discount
FROM positions
JOIN products ON positions.product_id = products.product_id;

-- Две оплаты на завершённый заказ: 40% и остаток.
INSERT INTO payments (payment_id, order_id, payment_date, amount, method)
SELECT
    order_id * 2,
    order_id,
    order_date + 1,
    ROUND(order_total * 0.4, 2),
    'bank_transfer'
FROM v_order_summary
WHERE status = 'completed';

INSERT INTO payments (payment_id, order_id, payment_date, amount, method)
SELECT
    order_id * 2 + 1,
    order_id,
    order_date + 2,
    order_total - paid_amount,
    'card'
FROM v_order_summary
WHERE status = 'completed';

COMMIT;
