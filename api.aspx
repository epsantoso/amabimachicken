<%@ Page Language="C#" %>
<%@ Import Namespace="System.Web.Script.Serialization" %>
<%@ Import Namespace="System.Collections.Generic" %>
<%@ Import Namespace="System.Linq" %>
<%@ Import Namespace="AmabimaChicken.Models" %>
<%@ Import Namespace="AmabimaChicken.DAL" %>
<%@ Import Namespace="AmabimaChicken.Helpers" %>

<script runat="server">
    private JavaScriptSerializer serializer = new JavaScriptSerializer();
    
    protected void Page_Load(object sender, EventArgs e)
    {
        Response.ContentType = "application/json";
        Response.Charset = "UTF-8";
        
        try
        {
            string action = Page.RouteData.Values["action"] as string ?? 
                          Request.QueryString["action"] ?? 
                          GetActionFromPath();
            
            string id = Page.RouteData.Values["id"] as string;
            
            switch (Request.HttpMethod.ToUpper())
            {
                case "GET":
                    HandleGet(action, id);
                    break;
                    
                case "POST":
                    HandlePost(action, id);
                    break;
                    
                case "PUT":
                    HandlePut(action, id);
                    break;
                    
                case "DELETE":
                    HandleDelete(action, id);
                    break;
                    
                default:
                    SendError(405, "Method not allowed");
                    break;
            }
        }
        catch (Exception ex)
        {
            SendError(500, "Server error: " + ex.Message);
        }
    }
    
    // ==================== GET REQUESTS ====================
    private void HandleGet(string action, string id)
    {
        switch (action.ToLower())
        {
            case "auth":
                HandleAuthGet(id);
                break;
                
            case "products":
                GetProducts(id);
                break;
                
            case "orders":
                HandleOrdersGet(id);
                break;
                
            case "reports":
                HandleReportsGet(id);
                break;
                
            case "dashboard":
                GetDashboardStats();
                break;
                
            case "test":
                TestConnection();
                break;
                
            default:
                SendError(404, "Endpoint not found: " + action);
                break;
        }
    }
    
    // ==================== POST REQUESTS ====================
    private void HandlePost(string action, string id)
    {
        switch (action.ToLower())
        {
            case "auth":
                HandleAuthPost(id);
                break;
                
            case "orders":
                CreateOrder();
                break;
                
            case "products":
                CreateProduct();
                break;
                
            default:
                SendError(404, "Endpoint not found: " + action);
                break;
        }
    }
    
    private void HandlePut(string action, string id)
    {
        switch (action.ToLower())
        {
            case "products":
                if (!string.IsNullOrEmpty(id))
                    UpdateProduct(id);
                else
                    SendError(400, "Product ID required");
                break;
                
            case "orders":
                if (!string.IsNullOrEmpty(id))
                    UpdateOrderStatus(id);
                else
                    SendError(400, "Order ID required");
                break;
                
            default:
                SendError(404, "Endpoint not found");
                break;
        }
    }
    
    private void HandleDelete(string action, string id)
    {
        switch (action.ToLower())
        {
            case "products":
                if (!string.IsNullOrEmpty(id))
                    DeleteProduct(id);
                else
                    SendError(400, "Product ID required");
                break;
                
            default:
                SendError(404, "Endpoint not found");
                break;
        }
    }
    
    // ==================== AUTH ENDPOINTS ====================
    private void HandleAuthGet(string subAction)
    {
        switch (subAction)
        {
            case "profile":
                GetUserProfile();
                break;
                
            case "validate":
                ValidateToken();
                break;
                
            default:
                SendError(400, "Invalid auth action");
                break;
        }
    }
    
    private void HandleAuthPost(string subAction)
    {
        // Jika tidak ada subAction, anggap sebagai login
        if (string.IsNullOrEmpty(subAction))
        {
            HandleLogin();
            return;
        }
        
        switch (subAction.ToLower())
        {
            case "login":
                HandleLogin();
                break;
                
            case "logout":
                HandleLogout();
                break;
                
            case "changepassword":
                ChangePassword();
                break;
                
            default:
                SendError(400, "Invalid auth action. Use: login, logout, or changepassword");
                break;
        }
    }
    
    private void HandleLogin()
    {
        var requestData = GetRequestData();
        string username = GetStringValue(requestData, "username");
        string password = GetStringValue(requestData, "password");
        
        if (string.IsNullOrEmpty(username) || string.IsNullOrEmpty(password))
        {
            SendError(400, "Username dan password diperlukan");
            return;
        }
        
        var authDAL = new AuthDAL();
        var user = authDAL.AuthenticateUser(username, password);
        
        if (user != null)
        {
            authDAL.UpdateLastLogin(user.UserId);
            
            string token = SecurityHelper.GenerateSecureToken(user.Username, user.UserId, user.RoleName);
            int expiryHours = 8;
            
            Response.Write(serializer.Serialize(new
            {
                success = true,
                message = "Login berhasil",
                token = token,
                tokenType = "Bearer",
                expiresIn = expiryHours * 3600,
                user = new
                {
                    userId = user.UserId,
                    username = user.Username,
                    fullName = user.FullName,
                    email = user.Email,
                    phone = user.Phone,
                    roleId = user.RoleId,
                    roleName = user.RoleName,
                    isActive = user.IsActive,
                    lastLogin = user.LastLogin.HasValue ? 
                        user.LastLogin.Value.ToString("yyyy-MM-dd HH:mm:ss") : null
                }
            }));
        }
        else
        {
            SendError(401, "Username atau password salah");
        }
    }
    
    private void GetUserProfile()
    {
        string token = GetTokenFromHeader();
        
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        
        if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
        {
            SendError(401, "Unauthorized");
            return;
        }
        
        var authDAL = new AuthDAL();
        var user = authDAL.GetUserById(userId);
        
        if (user == null)
        {
            SendError(404, "User not found");
            return;
        }
        
        Response.Write(serializer.Serialize(new
        {
            success = true,
            data = user
        }));
    }
    
    private void ValidateToken()
    {
        string token = GetTokenFromHeader() ?? GetStringValue(GetRequestData(), "token");
        
        if (string.IsNullOrEmpty(token))
        {
            SendError(400, "Token is required");
            return;
        }
        
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        bool isValid = SecurityHelper.ValidateSecureToken(token, out userId, out username, out role);
        bool isExpired = SecurityHelper.IsTokenExpired(token);
        
        Response.Write(serializer.Serialize(new
        {
            valid = isValid && !isExpired,
            expired = isExpired,
            userId = userId,
            username = username,
            role = role
        }));
    }
    
    private bool ValidateAuth(out int userId)
    {
        userId = 0;
        string token = GetTokenFromHeader();
        
        if (string.IsNullOrEmpty(token))
        {
            SendError(401, "Token is required");
            return false;
        }
        
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        string username;
        string role;
        
        if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
        {
            SendError(401, "Invalid or expired token");
            return false;
        }
        
        return true;
    }
    
    private void HandleLogout()
    {
        // In real app, you might blacklist the token
        Response.Write(serializer.Serialize(new
        {
            success = true,
            message = "Logout berhasil"
        }));
    }
    
    private void ChangePassword()
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        
        string token = GetTokenFromHeader();
        
        if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
        {
            SendError(401, "Unauthorized");
            return;
        }
        
        var requestData = GetRequestData();
        string oldPassword = GetStringValue(requestData, "oldPassword");
        string newPassword = GetStringValue(requestData, "newPassword");
        
        if (string.IsNullOrEmpty(oldPassword) || string.IsNullOrEmpty(newPassword))
        {
            SendError(400, "Old password and new password required");
            return;
        }
        
        // In real app, implement password change logic
        SendError(501, "Not implemented yet");
    }
    
    // ==================== PRODUCTS ENDPOINTS ====================
    private void GetProducts(string id)
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int productId;
        
        if (!string.IsNullOrEmpty(id) && int.TryParse(id, out productId))
        {
            // Get single product
            var productDAL = new ProductDAL();
            var product = productDAL.GetProductById(productId);
            
            if (product == null)
                SendError(404, "Product not found");
            else
                Response.Write(serializer.Serialize(new { success = true, data = product }));
        }
        else
        {
            // Get all products
            var productDAL = new ProductDAL();
            var products = productDAL.GetAllProducts();
            
            Response.Write(serializer.Serialize(new
            {
                success = true,
                data = products,
                count = products.Count,
                timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
            }));
        }
    }
    
    private void CreateProduct()
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        
        string token = GetTokenFromHeader();
        
        if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
        {
            SendError(401, "Unauthorized");
            return;
        }
        
        // Check permission (Admin or Manager only)
        if (role != "Admin" && role != "Manager")
        {
            SendError(403, "Access denied");
            return;
        }
        
        try
        {
            var requestData = GetRequestData();
            
            var product = new ProductRequest
            {
                Name = GetStringValue(requestData, "name"),
                Price = GetDecimalValue(requestData, "price"),
                Category = GetStringValue(requestData, "category"),
                Description = GetStringValue(requestData, "description"),
                IsAvailable = GetBoolValue(requestData, "isAvailable", true)
            };
            
            if (string.IsNullOrEmpty(product.Name) || product.Price <= 0)
            {
                SendError(400, "Product name and price are required");
                return;
            }
            
            var productDAL = new ProductDAL();
            int newProductId = productDAL.CreateProduct(product);
            
            Response.Write(serializer.Serialize(new
            {
                success = true,
                message = "Product created successfully",
                productId = newProductId,
                timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
            }));
        }
        catch (Exception ex)
        {
            SendError(500, "Error creating product: " + ex.Message);
        }
    }
    
    private void UpdateProduct(string id)
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int productId;
        
        if (!int.TryParse(id, out productId))
        {
            SendError(400, "Invalid product ID");
            return;
        }
        
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        
        string token = GetTokenFromHeader();
        
        if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
        {
            SendError(401, "Unauthorized");
            return;
        }
        
        if (role != "Admin" && role != "Manager")
        {
            SendError(403, "Access denied");
            return;
        }
        
        try
        {
            var requestData = GetRequestData();
            
            var product = new ProductRequest
            {
                Name = GetStringValue(requestData, "name"),
                Price = GetDecimalValue(requestData, "price"),
                Category = GetStringValue(requestData, "category"),
                Description = GetStringValue(requestData, "description"),
                IsAvailable = GetBoolValue(requestData, "isAvailable", true)
            };
            
            var productDAL = new ProductDAL();
            bool success = productDAL.UpdateProduct(productId, product);
            
            if (!success)
                SendError(404, "Product not found");
            else
                Response.Write(serializer.Serialize(new
                {
                    success = true,
                    message = "Product updated successfully"
                }));
        }
        catch (Exception ex)
        {
            SendError(500, "Error updating product: " + ex.Message);
        }
    }
    
    private void DeleteProduct(string id)
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int productId;
        
        if (!int.TryParse(id, out productId))
        {
            SendError(400, "Invalid product ID");
            return;
        }
        
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        
        string token = GetTokenFromHeader();
        
        if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
        {
            SendError(401, "Unauthorized");
            return;
        }
        
        if (role != "Admin")
        {
            SendError(403, "Access denied. Admin only.");
            return;
        }
        
        // In real app, implement soft delete or archive
        SendError(501, "Delete not implemented yet");
    }
    
    // ==================== ORDERS ENDPOINTS ====================
    private void HandleOrdersGet(string subAction)
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        
      //  string token = GetTokenFromHeader();
        
      // if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
       // {
       //     SendError(401, "Unauthorized");
       //     return;
       // }
        
        switch (subAction)
        {
            case "today":
                GetTodayOrders();
                break;
                
            case null:
            case "":
                // Get order by ID jika ada query string id
                string orderId = Request.QueryString["id"];
                if (!string.IsNullOrEmpty(orderId))
                    GetOrderById(orderId);
                else
                    SendError(400, "Specify order ID or 'today'");
                break;
                
            default:
                // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
                int orderIdNum;
                if (int.TryParse(subAction, out orderIdNum))
                    GetOrderById(subAction);
                else
                    SendError(400, "kutu kupret ");
                break;
        }
    }
    
    private void GetTodayOrders()
    {
        var orderDAL = new OrderDAL();
        var orders = orderDAL.GetTodayOrders();
        
        Response.Write(serializer.Serialize(new
        {
            success = true,
            data = orders,
            count = orders.Count,
            date = DateTime.Now.ToString("yyyy-MM-dd")
        }));
    }
    
    private void GetOrderById(string id)
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int orderId;
        
        if (!int.TryParse(id, out orderId))
        {
            SendError(400, "Invalid order ID");
            return;
        }
        
        var orderDAL = new OrderDAL();
        var order = orderDAL.GetOrderById(orderId);
        
        if (order == null)
            SendError(404, "Order not found");
        else
            Response.Write(serializer.Serialize(new { success = true, data = order }));
    }
    
    private void CreateOrder()
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        
        string token = GetTokenFromHeader();
        
        if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
        {
            SendError(401, "Unauthorized");
            return;
        }
        
        // Check permission (Cashier, Manager, Admin)
        if (role != "Cashier" && role != "Manager" && role != "Admin")
        {
            SendError(403, "Access denied. Cashier role required.");
            return;
        }
        
        try
        {
            var requestData = GetRequestData();
            
            var orderRequest = new OrderRequest
            {
                CustomerName = GetStringValue(requestData, "customerName", "Customer"),
                PaymentMethod = GetStringValue(requestData, "paymentMethod", "Cash"),
                Notes = GetStringValue(requestData, "notes", ""),
                Items = new List<OrderItemRequest>()
            };
            
            // Parse items - FIXED untuk C# 5.0: Pattern matching tanpa deklarasi variabel
            if (requestData.ContainsKey("items"))
            {
                var items = requestData["items"] as List<object>;
                if (items != null)
                {
                    foreach (var item in items)
                    {
                        if (item is Dictionary<string, object>)
                        {
                            Dictionary<string, object> itemDict = (Dictionary<string, object>)item;
                            orderRequest.Items.Add(new OrderItemRequest
                            {
                                ProductId = GetIntValue(itemDict, "productId"),
                                Quantity = GetIntValue(itemDict, "quantity", 1)
                            });
                        }
                    }
                }
            }
            
            if (orderRequest.Items.Count == 0)
            {
                SendError(400, "Order must contain at least one item");
                return;
            }
            
            var orderDAL = new OrderDAL();
            int orderId = orderDAL.CreateOrder(orderRequest, userId);
            
            Response.Write(serializer.Serialize(new
            {
                success = true,
                message = "Order created successfully",
                orderId = orderId,
                timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
            }));
        }
        catch (Exception ex)
        {
            SendError(500, "Error creating order: " + ex.Message);
        }
    }
    
    private void UpdateOrderStatus(string id)
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int orderId;
        
        if (!int.TryParse(id, out orderId))
        {
            SendError(400, "Invalid order ID");
            return;
        }
        
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        
        string token = GetTokenFromHeader();
        
        if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
        {
            SendError(401, "Unauthorized");
            return;
        }
        
        if (role != "Admin" && role != "Manager")
        {
            SendError(403, "Access denied");
            return;
        }
        
        var requestData = GetRequestData();
        string status = GetStringValue(requestData, "status");
        
        // In real app, update order status in database
        Response.Write(serializer.Serialize(new
        {
            success = true,
            message = string.Format("Order #{0} status updated to {1}", orderId, status)
        }));
    }
    
    // ==================== REPORTS ENDPOINTS ====================
    private void HandleReportsGet(string subAction)
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        
        string token = GetTokenFromHeader();
        
        if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
        {
            SendError(401, "Unauthorized");
            return;
        }
        
        if (role != "Admin" && role != "Manager")
        {
            SendError(403, "Access denied. Admin or Manager role required.");
            return;
        }
        
        switch (subAction)
        {
            case "daily":
                GetDailyReport();
                break;
                
            case "sales":
                GetSalesReport();
                break;
                
            default:
                SendError(400, "Invalid report type");
                break;
        }
    }
    
    private void GetDailyReport()
    {
        DateTime reportDate;
        if (!DateTime.TryParse(Request.QueryString["date"], out reportDate))
            reportDate = DateTime.Today;
        
        var orderDAL = new OrderDAL();
        var report = orderDAL.GetDailyReport(reportDate);
        
        Response.Write(serializer.Serialize(new
        {
            success = true,
            data = report
        }));
    }
    
    private void GetSalesReport()
    {
        // In real app, implement sales report
        var report = new
        {
            period = "Today",
            totalSales = 1250000,
            averageOrder = 62500,
            topProduct = "Ayam Goreng Crispy",
            ordersCount = 20
        };
        
        Response.Write(serializer.Serialize(new
        {
            success = true,
            data = report
        }));
    }
    
    // ==================== DASHBOARD ====================
    private void GetDashboardStats()
    {
        // FIXED untuk C# 5.0: Deklarasi variabel terlebih dahulu
        int userId;
        string username;
        string role;
        
        string token = GetTokenFromHeader();
        
        if (!SecurityHelper.ValidateSecureToken(token, out userId, out username, out role))
        {
            SendError(401, "Unauthorized");
            return;
        }
        
        var orderDAL = new OrderDAL();
        var productDAL = new ProductDAL();
        
        var todayReport = orderDAL.GetDailyReport(DateTime.Today);
        var products = productDAL.GetAllProducts();
        
        // FIXED untuk C# 5.0: Hitung manual tanpa LINQ Count() dengan predicate
        int availableProductsCount = 0;
        foreach (var product in products)
        {
            if (product.IsAvailable)
                availableProductsCount++;
        }
        
        var stats = new
        {
            todayOrders = todayReport.TotalOrders,
            todayRevenue = todayReport.TotalRevenue,
            totalProducts = products.Count,
            availableProducts = availableProductsCount,
            user = new { userId, username, role },
            serverTime = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
        };
        
        Response.Write(serializer.Serialize(new
        {
            success = true,
            data = stats
        }));
    }
    
    // ==================== TEST ENDPOINTS ====================
    private void TestConnection()
    {
        try
        {
            using (var conn = new System.Data.SqlClient.SqlConnection(
                System.Configuration.ConfigurationManager.ConnectionStrings["AmabimaChickenDB"].ConnectionString))
            {
                conn.Open();
                bool isConnected = conn.State == System.Data.ConnectionState.Open;
                
                Response.Write(serializer.Serialize(new
                {
                    success = true,
                    connected = isConnected,
                    message = "Database connection successful",
                    server = conn.DataSource,
                    database = conn.Database,
                    version = conn.ServerVersion,
                    timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
                }));
            }
        }
        catch (Exception ex)
        {
            Response.Write(serializer.Serialize(new
            {
                success = false,
                connected = false,
                message = "Database connection failed: " + ex.Message,
                timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
            }));
        }
    }
    
    // ==================== HELPER METHODS ====================
    private string GetActionFromPath()
    {
        string path = Request.Path.ToLower();
        
        if (path.Contains("/auth/")) return "auth";
        if (path.Contains("/products/")) return "products";
        if (path.Contains("/orders/")) return "orders";
        if (path.Contains("/reports/")) return "reports";
        
        var pathParts = path.Split('/');
        if (pathParts.Length > 0)
            return pathParts[pathParts.Length - 1];
        
        return "dashboard";
    }
    
    private Dictionary<string, object> GetRequestData()
    {
        try
        {
            string json = new System.IO.StreamReader(Request.InputStream).ReadToEnd();
            Request.InputStream.Position = 0;
            
            if (!string.IsNullOrEmpty(json))
            {
                return serializer.Deserialize<Dictionary<string, object>>(json);
            }
        }
        catch { }
        
        // Fallback to form data
        var formData = new Dictionary<string, object>();
        foreach (string key in Request.Form.AllKeys)
        {
            if (!string.IsNullOrEmpty(key))
                formData[key] = Request.Form[key];
        }
        
        return formData;
    }
    
    private string GetStringValue(Dictionary<string, object> data, string key, string defaultValue = "")
    {
        if (data != null && data.ContainsKey(key))
        {
            object value = data[key];
            if (value != null)
                return value.ToString();
        }
        
        return defaultValue;
    }
    
    private int GetIntValue(Dictionary<string, object> data, string key, int defaultValue = 0)
    {
        string value = GetStringValue(data, key);
        int result;
        return int.TryParse(value, out result) ? result : defaultValue;
    }
    
    private decimal GetDecimalValue(Dictionary<string, object> data, string key, decimal defaultValue = 0)
    {
        string value = GetStringValue(data, key);
        decimal result;
        return decimal.TryParse(value, out result) ? result : defaultValue;
    }
    
    private bool GetBoolValue(Dictionary<string, object> data, string key, bool defaultValue = false)
    {
        string value = GetStringValue(data, key);
        bool result;
        return bool.TryParse(value, out result) ? result : defaultValue;
    }
    
    private string GetTokenFromHeader()
    {
        string authHeader = Request.Headers["Authorization"];
        if (!string.IsNullOrEmpty(authHeader) && authHeader.StartsWith("Bearer "))
        {
            return authHeader.Substring(7);
        }
        return null;
    }
    
    private void SendError(int statusCode, string message)
    {
        Response.StatusCode = statusCode;
        Response.Write(serializer.Serialize(new
        {
            success = false,
            message = message,
            status = statusCode,
            timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
        }));
    }
</script>