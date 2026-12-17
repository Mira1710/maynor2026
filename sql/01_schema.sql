-- Выполнять один раз в новой базе printing_studio.
BEGIN;

CREATE TABLE categories (
    category_id INTEGER PRIMARY KEY,
    category_name TEXT NOT NULL UNIQUE
);

CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    customer_name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    segment TEXT NOT NULL CHECK (segment IN ('business', 'individual')),
    registered_at DATE NOT NULL
);

CREATE TABLE products (
    product_id INTEGER PRIMARY KEY,
    category_id INTEGER NOT NULL REFERENCES categories(category_id),
    product_name TEXT NOT NULL UNIQUE,
    price NUMERIC(12, 2) NOT NULL CHECK (price > 0)
);

CREATE TABLE orders (
    order_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    order_date DATE NOT NULL,
    due_date DATE NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('completed', 'cancelled', 'processing')),
    CHECK (due_date >= order_date)
);

CREATE TABLE order_items (
    order_id INTEGER REFERENCES orders(order_id),
    product_id INTEGER REFERENCES products(product_id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(12, 2) NOT NULL CHECK (unit_price > 0),
    discount NUMERIC(4, 3) NOT NULL DEFAULT 0 CHECK (discount >= 0 AND discount < 1),
    PRIMARY KEY (order_id, product_id)
);

CREATE TABLE payments (
    payment_id INTEGER PRIMARY KEY,
    order_id INTEGER NOT NULL REFERENCES orders(order_id),
    payment_date DATE NOT NULL,
    amount NUMERIC(14, 2) NOT NULL CHECK (amount > 0),
    method TEXT NOT NULL CHECK (method IN ('card', 'bank_transfer', 'cash'))
);

CREATE INDEX ON orders(customer_id);
CREATE INDEX ON orders(order_date);
CREATE INDEX ON order_items(product_id);
CREATE INDEX ON payments(order_id);

-- Сначала считаем позиции и платежи отдельно, чтобы суммы не удваивались.
CREATE VIEW v_order_summary AS
WITH items AS (
    SELECT
        order_id,
        SUM(quantity) AS units,
        SUM(ROUND(quantity * unit_price * (1 - discount), 2)) AS order_total
    FROM order_items
    GROUP BY order_id
),
pay AS (
    SELECT order_id, SUM(amount) AS paid_amount
    FROM payments
    GROUP BY order_id
)
SELECT
    orders.*,
    customers.segment,
    COALESCE(items.units, 0) AS units,
    COALESCE(items.order_total, 0) AS order_total,
    COALESCE(pay.paid_amount, 0) AS paid_amount,
    (
        orders.status = 'completed'
        AND COALESCE(items.order_total, 0) > 0
        AND COALESCE(pay.paid_amount, 0) >= COALESCE(items.order_total, 0)
    ) AS is_paid
FROM orders
JOIN customers ON orders.customer_id = customers.customer_id
LEFT JOIN items ON orders.order_id = items.order_id
LEFT JOIN pay ON orders.order_id = pay.order_id;

COMMIT;
