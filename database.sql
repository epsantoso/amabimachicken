-- ============================================
-- AMABIMA CHICKEN DATABASE SETUP
-- ============================================

CREATE DATABASE AmabimaChickenDB;
GO

USE AmabimaChickenDB;
GO

-- Table: Roles
CREATE TABLE Roles (
    RoleId INT PRIMARY KEY IDENTITY(1,1),
    RoleName NVARCHAR(50) NOT NULL UNIQUE,
    Description NVARCHAR(255),
    CreatedDate DATETIME DEFAULT GETDATE()
);
GO

-- Table: Users
CREATE TABLE Users (
    UserId INT PRIMARY KEY IDENTITY(1,1),
    Username NVARCHAR(50) NOT NULL UNIQUE,
    PasswordHash NVARCHAR(255) NOT NULL,
    FullName NVARCHAR(100) NOT NULL,
    Email NVARCHAR(100),
    Phone NVARCHAR(20),
    RoleId INT NOT NULL FOREIGN KEY REFERENCES Roles(RoleId),
    IsActive BIT DEFAULT 1,
    LastLogin DATETIME,
    CreatedDate DATETIME DEFAULT GETDATE()
);
GO

-- Table: Products
CREATE TABLE Products (
    ProductId INT PRIMARY KEY IDENTITY(1,1),
    Name NVARCHAR(100) NOT NULL,
    Price DECIMAL(18,2) NOT NULL CHECK (Price >= 0),
    Category NVARCHAR(50),
    Description NVARCHAR(500),
    IsAvailable BIT DEFAULT 1,
    CreatedDate DATETIME DEFAULT GETDATE()
);
GO

-- Table: Orders
CREATE TABLE Orders (
    OrderId INT PRIMARY KEY IDENTITY(1,1),
    OrderNumber NVARCHAR(50) NOT NULL UNIQUE,
    OrderDate DATETIME DEFAULT GETDATE(),
    CustomerName NVARCHAR(100) NOT NULL,
    TotalAmount DECIMAL(18,2) NOT NULL DEFAULT 0,
    Tax DECIMAL(18,2) NOT NULL DEFAULT 0,
    GrandTotal DECIMAL(18,2) NOT NULL DEFAULT 0,
    PaymentMethod NVARCHAR(50) DEFAULT 'Cash',
    PaymentStatus NVARCHAR(50) DEFAULT 'Pending',
    Notes NVARCHAR(500),
    CreatedBy INT FOREIGN KEY REFERENCES Users(UserId),
    CreatedDate DATETIME DEFAULT GETDATE()
);
GO

-- Table: OrderDetails
CREATE TABLE OrderDetails (
    OrderDetailId INT PRIMARY KEY IDENTITY(1,1),
    OrderId INT NOT NULL FOREIGN KEY REFERENCES Orders(OrderId) ON DELETE CASCADE,
    ProductId INT NOT NULL FOREIGN KEY REFERENCES Products(ProductId),
    Quantity INT NOT NULL CHECK (Quantity > 0),
    UnitPrice DECIMAL(18,2) NOT NULL,
    Subtotal DECIMAL(18,2) NOT NULL,
    CreatedDate DATETIME DEFAULT GETDATE()
);
GO

-- ============================================
-- SAMPLE DATA
-- ============================================

-- Insert Roles
INSERT INTO Roles (RoleName, Description) VALUES
('Admin', 'Administrator system dengan akses penuh'),
('Manager', 'Manager restoran'),
('Cashier', 'Kasir penjualan'),
('Kitchen', 'Staff dapur');
GO

-- Insert Users (password: admin123 untuk semua)
INSERT INTO Users (Username, PasswordHash, FullName, Email, Phone, RoleId) VALUES
('admin', '8C6976E5B5410415BDE908BD4DEE15DFB167A9C873FC4BB8A81F6F2AB448A918', 'Admin Amabima', 'admin@amabima.com', '08111111111', 1),
('manager', '8C6976E5B5410415BDE908BD4DEE15DFB167A9C873FC4BB8A81F6F2AB448A918', 'Manager Amabima', 'manager@amabima.com', '08122222222', 2),
('kasir1', '8C6976E5B5410415BDE908BD4DEE15DFB167A9C873FC4BB8A81F6F2AB448A918', 'Kasir Satu', 'kasir1@amabima.com', '08133333333', 3),
('kasir2', '8C6976E5B5410415BDE908BD4DEE15DFB167A9C873FC4BB8A81F6F2AB448A918', 'Kasir Dua', 'kasir2@amabima.com', '08144444444', 3);
GO

-- Insert Products
INSERT INTO Products (Name, Price, Category, Description) VALUES
('Ayam Goreng Crispy', 25000, 'Makanan', 'Ayam goreng tepung crispy dengan bumbu spesial'),
('Ayam Bakar Madu', 28000, 'Makanan', 'Ayam bakar dengan saus madu spesial'),
('Nasi Putih', 5000, 'Makanan', 'Nasi putih pulen'),
('Nasi Goreng Special', 20000, 'Makanan', 'Nasi goreng dengan ayam dan sayuran'),
('Es Teh Manis', 5000, 'Minuman', 'Es teh manis segar'),
('Es Jeruk', 8000, 'Minuman', 'Es jeruk peras asli'),
('Kentang Goreng', 15000, 'Snack', 'Kentang goreng renyah'),
('Onion Ring', 12000, 'Snack', 'Ring bawang goreng crispy');
GO

-- Insert Sample Orders
INSERT INTO Orders (OrderNumber, CustomerName, TotalAmount, Tax, GrandTotal, PaymentMethod, PaymentStatus, CreatedBy) VALUES
('AMB-20240115-001', 'Budi Santoso', 50000, 5000, 55000, 'Cash', 'Paid', 3),
('AMB-20240115-002', 'Siti Nurhaliza', 75000, 7500, 82500, 'QRIS', 'Paid', 3);
GO

-- Insert Order Details
INSERT INTO OrderDetails (OrderId, ProductId, Quantity, UnitPrice, Subtotal) VALUES
(1, 1, 2, 25000, 50000),
(2, 1, 1, 25000, 25000),
(2, 3, 2, 5000, 10000),
(2, 5, 4, 5000, 20000),
(2, 7, 2, 15000, 30000);
GO

-- ============================================
-- CREATE INDEXES FOR PERFORMANCE
-- ============================================

CREATE INDEX IX_Users_Username ON Users(Username);
CREATE INDEX IX_Users_RoleId ON Users(RoleId);
CREATE INDEX IX_Products_Category ON Products(Category);
CREATE INDEX IX_Products_IsAvailable ON Products(IsAvailable);
CREATE INDEX IX_Orders_OrderDate ON Orders(OrderDate);
CREATE INDEX IX_Orders_CreatedBy ON Orders(CreatedBy);
CREATE INDEX IX_OrderDetails_OrderId ON OrderDetails(OrderId);
CREATE INDEX IX_OrderDetails_ProductId ON OrderDetails(ProductId);
GO

-- ============================================
-- STORED PROCEDURES (Optional)
-- ============================================

CREATE PROCEDURE sp_GetDailySalesReport
    @ReportDate DATE
AS
BEGIN
    SELECT 
        @ReportDate as ReportDate,
        COUNT(*) as TotalOrders,
        SUM(TotalAmount) as TotalRevenue,
        SUM(Tax) as TotalTax,
        SUM(GrandTotal) as GrandTotal
    FROM Orders
    WHERE CAST(OrderDate AS DATE) = @ReportDate
END
GO

CREATE PROCEDURE sp_GetTopProducts
    @TopCount INT = 10
AS
BEGIN
    SELECT TOP(@TopCount)
        p.ProductId,
        p.Name,
        p.Category,
        SUM(od.Quantity) as TotalSold,
        SUM(od.Subtotal) as TotalRevenue
    FROM OrderDetails od
    INNER JOIN Products p ON od.ProductId = p.ProductId
    GROUP BY p.ProductId, p.Name, p.Category
    ORDER BY TotalSold DESC
END
GO