<%@ page import="java.sql.*, java.util.*" %>
<!DOCTYPE html>
<html>
<head>
    <title>View Requests (Grouped)</title>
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
    <h2>Existing Requests (Merged by ReqNo, AllotDate, ItemType)</h2>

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

                class Row {
                    int slno;
                    String reqno, requestedby, reqdate, allotdate, itemname, itemtype, allotcol;
                    int quantity;
                    double rate;
                }

                try {
                    Class.forName("com.mysql.cj.jdbc.Driver");
                    conn = DriverManager.getConnection(
                        "jdbc:mysql://localhost:3306/suji", 
                        "root", 
                        "manager"
                    );

                    stmt = conn.createStatement();
                    String sql = "SELECT * FROM allot ORDER BY reqno, allotdate, itemtype";
                    rs = stmt.executeQuery(sql);

                    // --- Step 1: Store all rows ---
                    List<Row> rows = new ArrayList<>();
                    while (rs.next()) {
                        Row r = new Row();
                      
                        r.reqno = rs.getString("reqno");
                        r.requestedby = rs.getString("requestedby");
                        r.reqdate = (rs.getString("reqdate") != null) ? rs.getString("reqdate").toString() : "";
                        r.allotdate = (rs.getString("allotdate") != null) ? rs.getString("allotdate").toString() : "";
                        r.itemname = rs.getString("itemname");
                        r.itemtype = rs.getString("itemtype");
                        r.quantity = rs.getInt("quantity");
                        r.rate = rs.getDouble("rate");
                        r.allotcol = rs.getString("allotcol");
                        rows.add(r);
                    }

                    // --- Step 2: Group by reqno + allotdate + itemtype ---
                    Map<String, List<Row>> groups = new LinkedHashMap<>();
                    for (Row r : rows) {
                        String key = r.reqno + "|" + r.allotdate + "|" + r.itemtype;
                        groups.computeIfAbsent(key, k -> new ArrayList<>()).add(r);
                    }

                    // --- Step 3: Render grouped table ---
                    for (Map.Entry<String, List<Row>> entry : groups.entrySet()) {
                        List<Row> group = entry.getValue();
                        int rowspan = group.size();
                        boolean first = true;

                        for (Row r : group) {
            %>
            <tr>
                <td><%= r.slno %></td>
                <% if (first) { %>
                    <td rowspan="<%= rowspan %>"><%= r.reqno %></td>
                <% } %>
                <td><%= r.requestedby %></td>
                <td><%= r.reqdate %></td>
                <% if (first) { %>
                    <td rowspan="<%= rowspan %>"><%= r.allotdate %></td>
                <% } %>
                <td><%= r.itemname %></td>
                <% if (first) { %>
                    <td rowspan="<%= rowspan %>"><%= r.itemtype %></td>
                <% } %>
                <td><%= r.quantity %></td>
                <td><%= r.rate %></td>
                <td><%= r.allotcol %></td>
            </tr>
            <%
                            first = false;
                        }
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
