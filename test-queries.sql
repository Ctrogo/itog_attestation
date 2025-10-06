-- test-queries.sql
-- Не менее 10 запросов: 5 SELECT (JOIN, агрегаты, фильтрация), 3 UPDATE, 2 DELETE

-- ---------- SELECTS ----------

-- 1) Список всех заказов за последние 7 дней с именем покупателя, категорией и описанием товара
SELECT o.id AS order_id, o.order_date, c.first_name, c.last_name,
       p.name AS product_name, p.category, o.quantity, p.price, o.total, s.name AS status
FROM orders o
JOIN customer c ON c.id = o.customer_id
JOIN product p ON p.id = o.product_id
JOIN order_status s ON s.id = o.status_id
WHERE o.order_date >= now() - interval '7 day'
ORDER BY o.order_date DESC;

-- 2) Топ-3 самых популярных товара (по сумме заказанных количеств) — весь магазин
SELECT p.id, p.name, p.category, SUM(o.quantity) AS total_sold
FROM orders o
JOIN product p ON p.id = o.product_id
GROUP BY p.id, p.name, p.category
ORDER BY total_sold DESC
LIMIT 3;

-- 3) Топ-3 в категории "Колбасы"
SELECT p.id, p.name, SUM(o.quantity) AS total_sold
FROM orders o
JOIN product p ON p.id = o.product_id
WHERE p.category = 'Колбасы'
GROUP BY p.id, p.name
ORDER BY total_sold DESC
LIMIT 3;

-- 4) Продукты с низким остатком (quantity <= 15)
SELECT id, name, category, quantity, price
FROM product
WHERE quantity <= 5
ORDER BY quantity ASC, name;

-- 5) Сумма продаж (total) по категориям за последние 30 дней
SELECT p.category, COUNT(o.id) AS orders_count, SUM(o.total) AS total_revenue
FROM orders o
JOIN product p ON p.id = o.product_id
WHERE o.order_date >= now() - interval '30 day'
GROUP BY p.category
ORDER BY total_revenue DESC;

-- ---------- UPDATE ----------

-- 6) UPDATE: Обновление количества на складе при покупке (пример для product_id=1: уменьшить на 2)
UPDATE product
SET quantity = quantity - 2
WHERE id = 1 AND quantity >= 2;

-- 7) UPDATE: Установить новую цену для товара (например product_id=22)
UPDATE product
SET price = 429.99
WHERE id = 22;

-- 8) UPDATE: Поменять статус заказов старше 30 дней на CANCELLED
UPDATE orders
SET status_id = (SELECT id FROM order_status WHERE name = 'CANCELLED' LIMIT 1)
WHERE order_date < now() - interval '30 day';

-- ---------- DELETE ----------

-- 9) DELETE: Удаление клиентов без заказов
DELETE FROM customer
WHERE id IN (
  SELECT c.id FROM customer c
  LEFT JOIN orders o ON o.customer_id = c.id
  WHERE o.id IS NULL
);

-- 10) DELETE: Удаление тестового товара по id (пример)
DELETE FROM product WHERE id = 999;


-- 11) Итог: количество заказов и общая сумма за последние 30 дней
SELECT COUNT(*) AS orders_count, COALESCE(SUM(total),0) AS total_sum
FROM orders
WHERE order_date >= now() - interval '30 day';
