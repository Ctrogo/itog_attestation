package itog_attestation;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;
import java.util.Scanner;

public class App {

    private static final String URL = "jdbc:postgresql://localhost:5432/ordersdb";
    private static final String USER = "postgres";
    private static final String PASSWORD = "2905";

    public static void main(String[] args) {
        try (Connection conn = DriverManager.getConnection(URL, USER, PASSWORD);
             Scanner sc = new Scanner(System.in)) {
            conn.setAutoCommit(false);
            System.out.println("Connected to PostgreSQL");

            boolean running = true;
            int lastProductId = -1;
            int lastCustomerId = -1;
            int lastOrderId = -1;

            while (running) {
                System.out.println("\n=== Меню CRUD ===");
                System.out.println("1. Вставка нового продукта и покупателя");
                System.out.println("2. Создание заказа для покупателя");
                System.out.println("3. Просмотр последних 5 заказов");
                System.out.println("4. Обновление цены и количества продукта");
                System.out.println("5. Удаление тестовых записей");
                System.out.println("6. Выход");
                System.out.print("Выберите действие: ");
                String choice = sc.nextLine();

                try {
                    switch (choice) {
                        case "1" -> {
                            lastProductId = createProduct(conn, sc);
                            lastCustomerId = createCustomer(conn, sc);
                        }
                        case "2" -> {
                            if (lastProductId == -1 || lastCustomerId == -1) {
                                System.out.println("Сначала создайте продукт и клиента (пункт 1).");
                            } else {
                                lastOrderId = createOrder(conn, sc, lastProductId, lastCustomerId);
                            }
                        }
                        case "3" -> showLastOrders(conn, 5);
                        case "4" -> {
                            if (lastProductId == -1) {
                                System.out.println("Сначала создайте продукт (пункт 1).");
                            } else {
                                updateProductInteractive(conn, sc, lastProductId);
                            }
                        }
                        case "5" -> deleteTestRecords(conn, lastOrderId, lastProductId, lastCustomerId);
                        case "6" -> running = false;
                        default -> System.out.println("Неверный выбор.");
                    }
                    conn.commit();
                } catch (SQLException e) {
                    System.err.println("Ошибка, выполняем rollback: " + e.getMessage());
                    conn.rollback();
                }
            }

        } catch (SQLException e) {
            e.printStackTrace();
        }
    }

    // ------------------- CRUD METHODS -------------------

    // Создание продукта
    private static int createProduct(Connection conn, Scanner sc) throws SQLException {
        System.out.print("Название продукта: ");
        String name = sc.nextLine();
        System.out.print("Описание: ");
        String desc = sc.nextLine();
        System.out.print("Цена: ");
        double price = Double.parseDouble(sc.nextLine());
        System.out.print("Количество: ");
        int quantity = Integer.parseInt(sc.nextLine());
        System.out.print("Категория: ");
        String category = sc.nextLine();

        int id = getOrInsertProduct(conn, name, desc, price, quantity, category);
        System.out.println("Продукт добавлен или уже существует с ID: " + id);
        return id;
    }

    // Создание клиента
    private static int createCustomer(Connection conn, Scanner sc) throws SQLException {
        System.out.print("Имя: ");
        String firstName = sc.nextLine();
        System.out.print("Фамилия: ");
        String lastName = sc.nextLine();
        System.out.print("Телефон: ");
        String phone = sc.nextLine();
        System.out.print("Email: ");
        String email = sc.nextLine();

        int id = getOrInsertCustomer(conn, firstName, lastName, phone, email);
        System.out.println("Клиент добавлен или уже существует с ID: " + id);
        return id;
    }

    // Создание заказа
    private static int createOrder(Connection conn, Scanner sc, int productId, int customerId) throws SQLException {
        System.out.print("Количество для заказа: ");
        int quantity = Integer.parseInt(sc.nextLine());
        int orderId = insertOrder(conn, productId, customerId, quantity);
        System.out.println("Заказ создан с ID: " + orderId);
        return orderId;
    }

    // Просмотр последних N заказов
    private static void showLastOrders(Connection conn, int limit) throws SQLException {
        String sql = "SELECT o.id, o.order_date, c.first_name, c.last_name, p.name AS product_name, p.category, o.quantity, o.total " +
                "FROM orders o " +
                "JOIN customer c ON c.id = o.customer_id " +
                "JOIN product p ON p.id = o.product_id " +
                "ORDER BY o.order_date DESC LIMIT ?";
        try (PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, limit);
            ResultSet rs = stmt.executeQuery();
            System.out.println("Последние " + limit + " заказов:");
            while (rs.next()) {
                System.out.println("Order ID: " + rs.getInt("id") +
                        ", Date: " + rs.getTimestamp("order_date") +
                        ", Customer: " + rs.getString("first_name") + " " + rs.getString("last_name") +
                        ", Product: " + rs.getString("product_name") +
                        ", Category: " + rs.getString("category") +
                        ", Quantity: " + rs.getInt("quantity") +
                        ", Total: " + rs.getDouble("total"));
            }
        }
    }

    // Обновление продукта
    private static void updateProductInteractive(Connection conn, Scanner sc, int productId) throws SQLException {
        System.out.print("Новая цена: ");
        double newPrice = Double.parseDouble(sc.nextLine());
        System.out.print("Новое количество: ");
        int newQuantity = Integer.parseInt(sc.nextLine());

        String sql = "UPDATE product SET price = ?, quantity = ? WHERE id = ?";
        try (PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setDouble(1, newPrice);
            stmt.setInt(2, newQuantity);
            stmt.setInt(3, productId);
            int updated = stmt.executeUpdate();
            System.out.println("Обновлен продукт ID " + productId + ", строки: " + updated);
        }
    }

    // Удаление тестовых записей
    private static void deleteTestRecords(Connection conn, int orderId, int productId, int customerId) throws SQLException {
        if (orderId != -1) deleteOrder(conn, orderId);
        if (productId != -1) deleteProduct(conn, productId);
        if (customerId != -1) deleteCustomer(conn, customerId);
        System.out.println("Тестовые записи удалены.");
    }

    // ------------------- HELPERS -------------------

    private static int getOrInsertProduct(Connection conn, String name, String desc, double price, int quantity, String category) throws SQLException {
        String selectSql = "SELECT id FROM product WHERE name = ?";
        try (PreparedStatement stmt = conn.prepareStatement(selectSql)) {
            stmt.setString(1, name);
            ResultSet rs = stmt.executeQuery();
            if (rs.next()) return rs.getInt("id");
        }

        String insertSql = "INSERT INTO product (name, description, price, quantity, category) VALUES (?, ?, ?, ?, ?) RETURNING id";
        try (PreparedStatement stmt = conn.prepareStatement(insertSql)) {
            stmt.setString(1, name);
            stmt.setString(2, desc);
            stmt.setDouble(3, price);
            stmt.setInt(4, quantity);
            stmt.setString(5, category);
            ResultSet rs = stmt.executeQuery();
            if (rs.next()) return rs.getInt(1);
        }
        throw new SQLException("Не удалось добавить продукт");
    }

    private static int getOrInsertCustomer(Connection conn, String firstName, String lastName, String phone, String email) throws SQLException {
        String selectSql = "SELECT id FROM customer WHERE email = ?";
        try (PreparedStatement stmt = conn.prepareStatement(selectSql)) {
            stmt.setString(1, email);
            ResultSet rs = stmt.executeQuery();
            if (rs.next()) return rs.getInt("id");
        }

        String insertSql = "INSERT INTO customer (first_name, last_name, phone, email) VALUES (?, ?, ?, ?) RETURNING id";
        try (PreparedStatement stmt = conn.prepareStatement(insertSql)) {
            stmt.setString(1, firstName);
            stmt.setString(2, lastName);
            stmt.setString(3, phone);
            stmt.setString(4, email);
            ResultSet rs = stmt.executeQuery();
            if (rs.next()) return rs.getInt(1);
        }
        throw new SQLException("Не удалось добавить клиента");
    }

    private static int insertOrder(Connection conn, int productId, int customerId, int quantity) throws SQLException {
        String sql = "INSERT INTO orders (product_id, customer_id, quantity, status_id) VALUES (?, ?, ?, 1) RETURNING id";
        try (PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, productId);
            stmt.setInt(2, customerId);
            stmt.setInt(3, quantity);
            ResultSet rs = stmt.executeQuery();
            if (rs.next()) return rs.getInt(1);
        }
        throw new SQLException("Не удалось создать заказ");
    }

    private static void deleteOrder(Connection conn, int orderId) throws SQLException {
        try (PreparedStatement stmt = conn.prepareStatement("DELETE FROM orders WHERE id = ?")) {
            stmt.setInt(1, orderId);
            stmt.executeUpdate();
        }
    }

    private static void deleteProduct(Connection conn, int productId) throws SQLException {
        try (PreparedStatement stmt = conn.prepareStatement("DELETE FROM product WHERE id = ?")) {
            stmt.setInt(1, productId);
            stmt.executeUpdate();
        }
    }

    private static void deleteCustomer(Connection conn, int customerId) throws SQLException {
        try (PreparedStatement stmt = conn.prepareStatement("DELETE FROM customer WHERE id = ?")) {
            stmt.setInt(1, customerId);
            stmt.executeUpdate();
        }
    }
}


