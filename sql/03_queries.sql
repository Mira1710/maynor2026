-- 1. Какие завершённые заказы поступили в декабре?
SELECT *
FROM orders
WHERE status = 'completed'
  AND order_date >= DATE '2025-12-01'
  AND order_date < DATE '2026-01-01'
ORDER BY order_date, order_id;

-- 2. Какова выручка по месяцам?
SELECT
    DATE_TRUNC('month', order_date)::DATE AS month,
    COUNT(*) AS orders,
    SUM(order_total) AS revenue
FROM v_order_summary
WHERE is_paid = TRUE
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY month;

-- 3. Кто оформил каждый заказ? JOIN двух таблиц.
SELECT orders.order_id, orders.order_date, customers.customer_name
FROM orders
JOIN customers ON orders.customer_id = customers.customer_id
ORDER BY orders.order_id;

-- 4. Какие десять товаров лидируют по выручке?
SELECT
    products.product_id,
    products.product_name,
    SUM(ROUND(order_items.quantity * order_items.unit_price * (1 - order_items.discount), 2)) AS revenue
FROM products
JOIN order_items ON products.product_id = order_items.product_id
JOIN v_order_summary ON order_items.order_id = v_order_summary.order_id
WHERE v_order_summary.is_paid = TRUE
GROUP BY products.product_id, products.product_name
ORDER BY revenue DESC, products.product_id
LIMIT 10;

-- 5. Какие категории приносят выручку? JOIN нескольких таблиц.
SELECT
    categories.category_name,
    SUM(ROUND(order_items.quantity * order_items.unit_price * (1 - order_items.discount), 2)) AS revenue
FROM categories
JOIN products ON categories.category_id = products.category_id
JOIN order_items ON products.product_id = order_items.product_id
JOIN v_order_summary ON order_items.order_id = v_order_summary.order_id
WHERE v_order_summary.is_paid = TRUE
GROUP BY categories.category_name
ORDER BY revenue DESC;

-- 6. Какие клиенты не размещали заказы? LEFT JOIN.
SELECT customers.customer_id, customers.customer_name
FROM customers
LEFT JOIN orders ON customers.customer_id = orders.customer_id
WHERE orders.order_id IS NULL
ORDER BY customers.customer_id;

-- 7. У кого есть хотя бы две оплаченные покупки? HAVING.
SELECT customer_id, COUNT(*) AS paid_orders
FROM v_order_summary
WHERE is_paid = TRUE
GROUP BY customer_id
HAVING COUNT(*) >= 2
ORDER BY paid_orders DESC, customer_id;

-- 8. Какие оплаченные заказы выше среднего чека? Подзапрос.
SELECT order_id, order_total
FROM v_order_summary
WHERE is_paid = TRUE
  AND order_total > (
      SELECT AVG(order_total)
      FROM v_order_summary
      WHERE is_paid = TRUE
  )
ORDER BY order_total DESC;

-- 9. Как растёт накопленная выручка по месяцам? CTE и оконная функция.
WITH monthly AS (
    SELECT
        DATE_TRUNC('month', order_date)::DATE AS month,
        SUM(order_total) AS revenue
    FROM v_order_summary
    WHERE is_paid = TRUE
    GROUP BY DATE_TRUNC('month', order_date)
)
SELECT
    month,
    revenue,
    SUM(revenue) OVER (ORDER BY month) AS total_revenue
FROM monthly
ORDER BY month;

-- 10. Как ранжируются товары внутри категории? RANK, включая товары без продаж.
WITH sales AS (
    SELECT
        order_items.product_id,
        SUM(ROUND(order_items.quantity * order_items.unit_price * (1 - order_items.discount), 2)) AS revenue
    FROM order_items
    JOIN v_order_summary ON order_items.order_id = v_order_summary.order_id
    WHERE v_order_summary.is_paid = TRUE
    GROUP BY order_items.product_id
)
SELECT
    products.product_id,
    products.product_name,
    products.category_id,
    COALESCE(sales.revenue, 0) AS revenue,
    RANK() OVER (
        PARTITION BY products.category_id
        ORDER BY COALESCE(sales.revenue, 0) DESC
    ) AS category_rank
FROM products
LEFT JOIN sales ON products.product_id = sales.product_id
ORDER BY products.category_id, category_rank, products.product_id;

-- 11. Каков средний чек? AOV = выручка / число оплаченных заказов.
SELECT
    SUM(order_total) AS revenue,
    COUNT(*) AS paid_orders,
    ROUND(AVG(order_total), 2) AS average_order_value
FROM v_order_summary
WHERE is_paid = TRUE;

-- 12. Какова доля повторных покупателей? RPR = повторные / все покупатели * 100%.
WITH buyers AS (
    SELECT customer_id, COUNT(*) AS paid_orders
    FROM v_order_summary
    WHERE is_paid = TRUE
    GROUP BY customer_id
)
SELECT
    COUNT(*) AS buyers,
    SUM(CASE WHEN paid_orders >= 2 THEN 1 ELSE 0 END) AS repeat_buyers,
    ROUND(
        100.0 * SUM(CASE WHEN paid_orders >= 2 THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_purchase_rate
FROM buyers;
