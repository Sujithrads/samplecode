<%@ page import="java.sql.*" %>
<!DOCTYPE html>
<html>
<head>
    <title>View Requests</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 20px;
            background-color: #f8f9fa;
        }
        h2 {
            text-align: center;
        }
        table {
            width: 100%;
            border-collapse: collapse;
            background-color: white;
        }
        th, td {
            border: 1px solid #ddd;
            padding: 8px;
            text-align: center;
        }
        th {
            background-color: #007BFF;
            color: white;
        }
        tr:nth-child(even) {
            background-color: #f2f2f2;
        }
    </style>
</head>
<body>
    <h2>Existing Requests</h2>

    <table>
        <thead>
            <tr>
                <th>SL No</th>
                <th>Request No</th>
                <th>Requested By</th>
                <th>Request Date</th>
                <th>Allotment Date</th>
                <th>Item Name</th>
                <th>Item Type</th>
                <th>Quantity</th>
                <th>Rate</th>
                <th>Allotment Column</th>
            </tr>
        </thead>
        <tbody>
            <%
                Connection conn = null;
                Statement stmt = null;
                ResultSet rs = null;
                
                try {
                    // Database connection details
                    Class.forName("com.mysql.cj.jdbc.Driver");
                    conn = DriverManager.getConnection(
                        "jdbc:mysql://localhost:3306/suji", 
                        "root", 
                        "manager"
                    );
                    
                    stmt = conn.createStatement();
                    String sql = "SELECT * FROM allot ";
                    rs = stmt.executeQuery(sql);
                    
                    // Loop through and display each row
                    while (rs.next()) {
            %>
            <tr>
                <td><%= rs.getInt("sl.no") %></td>
                <td><%= rs.getString("reqno") %></td>
                <td><%= rs.getString("requestedby") %></td>
                <td><%= rs.getString("reqdate") %></td>
                <td><%= rs.getString("allotdate") %></td>
                <td><%= rs.getString("itemname") %></td>
                <td><%= rs.getString("itemtype") %></td>
                <td><%= rs.getInt("quantity") %></td>
                <td><%= rs.getDouble("rate") %></td>
                
            </tr>
            <%
                    }
                } catch (Exception e) {
                    out.println("<tr><td colspan='10'>Error: " + e.getMessage() + "</td></tr>");
                } finally {
                    try {
                        if (rs != null) rs.close();
                        if (stmt != null) stmt.close();
                        if (conn != null) conn.close();
                    } catch (SQLException e) {
                        e.printStackTrace();
                    }
                }
            %>
        </tbody>
    </table>
</body>
</html>
