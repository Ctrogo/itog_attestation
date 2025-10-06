-- schema.sql
-- Схема БД для учета заказов (idempotent: CREATE TABLE IF NOT EXISTS, INSERT ... ON CONFLICT DO NOTHING)


CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- order_status
CREATE TABLE IF NOT EXISTS order_status (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL
);
COMMENT ON TABLE order_status IS 'Справочник статусов заказов';
COMMENT ON COLUMN order_status.id IS 'PK: идентификатор статуса';
COMMENT ON COLUMN order_status.name IS 'Название статуса';

-- product
CREATE TABLE IF NOT EXISTS product (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    price NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    quantity INTEGER NOT NULL CHECK (quantity >= 0),
    category VARCHAR(100),
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT now()
);
COMMENT ON TABLE product IS 'Товары магазина (фрукты/овощи/колбасы/напитки)';
COMMENT ON COLUMN product.id IS 'PK: идентификатор товара';
COMMENT ON COLUMN product.price IS 'Цена товара (₽)';
COMMENT ON COLUMN product.quantity IS 'Количество на складе';

-- customer
CREATE TABLE IF NOT EXISTS customer (
    id SERIAL PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    phone VARCHAR(50),
    email VARCHAR(200),
    created_at TIMESTAMP WITHOUT TIME ZONE DEFAULT now()
);
COMMENT ON TABLE customer IS 'Клиенты';
COMMENT ON COLUMN customer.id IS 'PK: идентификатор клиента';

-- orders
CREATE TABLE IF NOT EXISTS orders (
    id SERIAL PRIMARY KEY,
    product_id INTEGER NOT NULL,
    customer_id INTEGER NOT NULL,
    order_date TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT now(),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    status_id INTEGER NOT NULL DEFAULT 1,
    total NUMERIC(12,2) GENERATED ALWAYS AS (quantity * (SELECT price FROM product WHERE product.id = product_id)) STORED
);
COMMENT ON TABLE orders IS 'Заказы клиентов';
COMMENT ON COLUMN orders.total IS 'Сумма заказа (quantity * price)';

-- Foreign keys
ALTER TABLE IF EXISTS orders
    ADD CONSTRAINT IF NOT EXISTS fk_orders_product FOREIGN KEY (product_id) REFERENCES product (id) ON DELETE RESTRICT;

ALTER TABLE IF EXISTS orders
    ADD CONSTRAINT IF NOT EXISTS fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customer (id) ON DELETE CASCADE;

ALTER TABLE IF EXISTS orders
    ADD CONSTRAINT IF NOT EXISTS fk_orders_status FOREIGN KEY (status_id) REFERENCES order_status (id) ON DELETE RESTRICT;

-- Indexes
CREATE INDEX IF NOT EXISTS idx_orders_product_id ON orders (product_id);
CREATE INDEX IF NOT EXISTS idx_orders_customer_id ON orders (customer_id);
CREATE INDEX IF NOT EXISTS idx_orders_order_date ON orders (order_date);

-- order_status initial data
INSERT INTO order_status (id, name)
VALUES
  (1, 'NEW') ON CONFLICT (id) DO NOTHING,
  (2, 'PAID') ON CONFLICT (id) DO NOTHING,
  (3, 'SHIPPED') ON CONFLICT (id) DO NOTHING,
  (4, 'CANCELLED') ON CONFLICT (id) DO NOTHING,
  (5, 'COMPLETED') ON CONFLICT (id) DO NOTHING;

-- PRODUCTS
-- 1..10: Фрукты (как раньше)
INSERT INTO product (id, name, description, price, quantity, category)
VALUES
  (1, 'Бананы', 'Бананы поштучно, 1 кг', 139.99, 100, 'Фрукты'),
  (2, 'Яблоки Гала', 'Яблоки Гала поштучно', 159.99, 120, 'Фрукты'),
  (3, 'Яблоки свежий урожай', 'Яблоки, отечественные', 89.99, 200, 'Фрукты'),
  (4, 'Персики свежие', 'Свежие персики', 249.99, 60, 'Фрукты'),
  (5, 'Груша Нэши', 'Груша Нэши', 189.99, 80, 'Фрукты'),
  (6, 'Лимоны', 'Лимоны поштучно', 199.99, 50, 'Фрукты'),
  (7, 'Виноград черный', 'Виноград (черный)', 169.99, 70, 'Фрукты'),
  (8, 'Слива Стэнлей', 'Слива Стэнлей', 199.99, 40, 'Фрукты'),
  (9, 'Дыня Канталупа', 'Дыня канталупа', 99.99, 30, 'Фрукты'),
  (10, 'Мандарины', 'Мандарины, 1 кг', 249.99, 90, 'Фрукты')
ON CONFLICT (id) DO NOTHING;

-- 11..20: Овощи (10 строк)
INSERT INTO product (id, name, description, price, quantity, category)
VALUES
  (11, 'Картофель', 'Картофель свежий, мешок 1 кг', 49.99, 300, 'Овощи'),
  (12, 'Морковь', 'Морковь корнеплод, 1 кг', 59.99, 200, 'Овощи'),
  (13, 'Свекла', 'Свекла, 1 кг', 39.99, 150, 'Овощи'),
  (14, 'Лук репчатый', 'Лук репчатый, 1 кг', 29.99, 250, 'Овощи'),
  (15, 'Капуста белокочанная', 'Капуста, шт.', 69.99, 120, 'Овощи'),
  (16, 'Огурцы', 'Огурцы свежие, 1 кг', 119.99, 110, 'Овощи'),
  (17, 'Помидоры', 'Помидоры, 1 кг', 169.99, 90, 'Овощи'),
  (18, 'Чеснок', 'Чеснок, 1 головка', 39.99, 400, 'Овощи'),
  (19, 'Перец болгарский', 'Перец болгарский, 1 кг', 249.99, 60, 'Овощи'),
  (20, 'Баклажан', 'Баклажан, 1 кг', 129.99, 70, 'Овощи')
ON CONFLICT (id) DO NOTHING;

-- 21..30: Колбасы (10 строк)
INSERT INTO product (id, name, description, price, quantity, category)
VALUES
  (21, 'Колбаса Докторская', 'Колбаса вареная, 1 кг', 399.99, 80, 'Колбасы'),
  (22, 'Колбаса Московская', 'Колбаса вареная, 1 кг', 449.99, 70, 'Колбасы'),
  (23, 'Копчёная колбаса', 'Колбаса копченая, 1 кг', 549.99, 60, 'Колбасы'),
  (24, 'Колбаса Салями', 'Салями, 1 кг', 699.99, 50, 'Колбасы'),
  (25, 'Колбаса Бекон', 'Копченый бекон, 1 кг', 799.99, 40, 'Колбасы'),
  (26, 'Колбаса Черкизовская', 'Колбаса, 1 кг', 379.99, 90, 'Колбасы'),
  (27, 'Колбаса Любительская', 'Колбаса полукопченая, 1 кг', 459.99, 75, 'Колбасы'),
  (28, 'Колбаса Краковская', 'Краковская колбаса, 1 кг', 629.99, 45, 'Колбасы'),
  (29, 'Панчетта', 'Панчетта (итальянская), 1 кг', 899.99, 20, 'Колбасы'),
  (30, 'Венская колбаса', 'Венская, 1 кг', 349.99, 100, 'Колбасы')
ON CONFLICT (id) DO NOTHING;

-- 31..40: Напитки (10 строк)
INSERT INTO product (id, name, description, price, quantity, category)
VALUES
  (31, 'Вода питьевая 0.5L', 'Бутылка 0.5 л', 39.99, 500, 'Напитки'),
  (32, 'Вода минеральная 1.5L', 'Минеральная вода 1.5 л', 69.99, 300, 'Напитки'),
  (33, 'Сок яблочный 1L', 'Сок яблочный 1 л', 119.99, 200, 'Напитки'),
  (34, 'Сок апельсиновый 1L', 'Сок апельсиновый 1 л', 129.99, 200, 'Напитки'),
  (35, 'Чай холодный 0.5L', 'Чай в бутылке 0.5 л', 79.99, 180, 'Напитки'),
  (36, 'Квас 1L', 'Квас домашний 1 л', 89.99, 160, 'Напитки'),
  (37, 'Морс 1L', 'Морс ягодный 1 л', 99.99, 150, 'Напитки'),
  (38, 'Лимонад 1L', 'Лимонад 1 л', 79.99, 220, 'Напитки'),
  (39, 'Энергетик 0.5L', 'Энергетический напиток 0.5 л', 159.99, 130, 'Напитки'),
  (40, 'Кофе готовый 0.25L', 'Кофе в бутылке 0.25 л', 139.99, 140, 'Напитки')
ON CONFLICT (id) DO NOTHING;

-- CUSTOMERS (10)
INSERT INTO customer (id, first_name, last_name, phone, email)
VALUES
  (1, 'Владимир', 'Путин', '+7-900-000-0001', 'vladimir.putin@example.com'),
  (2, 'Дмитрий', 'Медведев', '+7-900-000-0002', 'dmitry.medvedev@example.com'),
  (3, 'Сергей', 'Лавров', '+7-900-000-0003', 'sergey.lavrov@example.com'),
  (4, 'Сергей', 'Шойгу', '+7-900-000-0004', 'sergey.shoigu@example.com'),
  (5, 'Алексей', 'Навальный', '+7-900-000-0005', 'alexey.navalny@example.com'),
  (6, 'Михаил', 'Мишустин', '+7-900-000-0006', 'mikhail.mishustin@example.com'),
  (7, 'Мария', 'Захарова', '+7-900-000-0007', 'maria.zakharova@example.com'),
  (8, 'Вячеслав', 'Володин', '+7-900-000-0008', 'vyacheslav.volodin@example.com'),
  (9, 'Валентина', 'Матвиенко', '+7-900-0000009', 'valentina.matvienko@example.com'),
  (10, 'Игорь', 'Сечин', '+7-900-000-0010', 'igor.sechin@example.com')
ON CONFLICT (id) DO NOTHING;

-- ORDERS — примеры с разными категориями
INSERT INTO orders (id, product_id, customer_id, order_date, quantity, status_id)
VALUES
  (1, 1, 1, now() - interval '1 day', 2, 5),
  (2, 3, 2, now() - interval '2 day', 5, 2),
  (3, 12, 3, now() - interval '8 day', 3, 1),   -- морковь (Овощи)
  (4, 22, 4, now() - interval '3 day', 2, 3),   -- колбаса (Колбасы)
  (5, 1, 5, now() - interval '6 day', 10, 5),
  (6, 31, 6, now() - interval '1 hour', 6, 1), -- вода (Напитки)
  (7, 25, 7, now() - interval '12 day', 1, 4),  -- бекон/колбаса (Колбасы)
  (8, 15, 8, now() - interval '4 day', 5, 2),   -- капуста (Овощи)
  (9, 36, 9, now() - interval '5 day', 2, 5),   -- квас (Напитки)
  (10, 7, 10, now() - interval '7 day', 6, 3),
  (11, 19, 2, now() - interval '2 hour', 4, 1), -- перец (Овощи)
  (12, 28, 5, now() - interval '10 minute', 2, 2) -- краковская (Колбасы)
ON CONFLICT (id) DO NOTHING;
