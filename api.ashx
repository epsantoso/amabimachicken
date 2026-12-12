<%@ WebHandler Language="C#" Class="ApiHandler" %>

using System;
using System.Web;
using System.Web.Script.Serialization;

public class ApiHandler : IHttpHandler
{
    public void ProcessRequest(HttpContext context)
    {
        context.Response.ContentType = "application/json";
        var serializer = new JavaScriptSerializer();
        
        try
        {
            string action = context.Request.QueryString["action"] ?? "test";
            
            object response;
            
            switch (action.ToLower())
            {
                case "login":
                    response = new
                    {
                        success = true,
                        token = "test_token",
                        user = new { id = 1, name = "Admin" }
                    };
                    break;
                    
                case "test":
                default:
                    response = new
                    {
                        success = true,
                        message = "API is working",
                        timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
                    };
                    break;
            }
            
            context.Response.Write(serializer.Serialize(response));
        }
        catch (Exception ex)
        {
            context.Response.StatusCode = 500;
            context.Response.Write(serializer.Serialize(new
            {
                success = false,
                error = ex.Message
            }));
        }
    }
    
    public bool IsReusable { get { return false; } }
}