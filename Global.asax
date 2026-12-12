<%@ Application Language="C#" %>

<script runat="server">
    void Application_Start(object sender, EventArgs e)
    {
        // Setup routing
        System.Web.Routing.RouteTable.Routes.MapPageRoute(
            "ApiRoute",
            "api/{action}/{id}",
            "~/api.aspx"
        );
        
        System.Web.Routing.RouteTable.Routes.MapPageRoute(
            "DefaultRoute",
            "",
            "~/index.html"
        );
    }
    
    void Application_BeginRequest(object sender, EventArgs e)
    {
        // Enable CORS
        HttpContext.Current.Response.AddHeader("Access-Control-Allow-Origin", "*");
        
        if (HttpContext.Current.Request.HttpMethod == "OPTIONS")
        {
            HttpContext.Current.Response.AddHeader("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
            HttpContext.Current.Response.AddHeader("Access-Control-Allow-Headers", "Content-Type, Authorization, Accept, X-Requested-With");
            HttpContext.Current.Response.AddHeader("Access-Control-Max-Age", "1728000");
            HttpContext.Current.Response.End();
        }
    }
</script>