<%@ page import="java.sql.*, java.util.*" %>
<!DOCTYPE html>
<html>
<head>
    <title>Request Report (Grouped & Totalled)</title>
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
            border: 1px solid #ccc;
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
        tfoot td {
            font-weight: bold;
            background-color: #e9ecef;
        }
    </style>
</head>
<body>
    <h2>Request Report (Merged + Count + Grand Total)</h2>

    <table>
        <thead>
            <tr>
               
                <th>Requested By</th>
                <th>Request Date</th>
                <th>Request No</th>
                <th>Allotment Date</th>
                <th>Item Name</th>
                <th>Item Type</th>
                <th>Quantity</th>
                <th>Rate</th>
                <th>Count (Qty × Rate)</th>
                <th>Allotment Column</th>
            </tr>
        </thead>
        <tbody>
        <%
            Connection conn = null;
            Statement stmt = null;
            ResultSet rs = null;

            class Row {
                int slno, quantity;
                double rate, count;
                String reqno, requestedby, reqdate, allotdate, itemname, itemtype, allotcol;
            }

            try {
                Class.forName("com.mysql.cj.jdbc.Driver");
                conn = DriverManager.getConnection(
                    "jdbc:mysql://localhost:3306/suji",
                    "root",
                    "manager"
                );

                stmt = conn.createStatement();
                String sql = "SELECT * FROM allot ORDER BY requestedby, reqdate, reqno, allotdate, itemtype";
                rs = stmt.executeQuery(sql);

                // Step 1: Read all rows
                List<Row> allRows = new ArrayList<>();
                while (rs.next()) {
                    Row r = new Row();
                   
                    r.reqno = rs.getString("reqno");
                    r.requestedby = rs.getString("requestedby");
                    r.reqdate = rs.getString("reqdate");
                    r.allotdate = rs.getString("allotdate");
                    r.itemname = rs.getString("itemname");
                    r.itemtype = rs.getString("itemtype");
                    r.quantity = rs.getInt("quantity");
                    r.rate = rs.getDouble("rate");
                    r.count = r.quantity * r.rate;
                    r.allotcol = rs.getString("allotcol");
                    allRows.add(r);
                }

                // Step 2: Group by requestedby + reqdate
                Map<String, List<Row>> mainGroups = new LinkedHashMap<>();
                for (Row r : allRows) {
                    String key = r.requestedby + "|" + r.reqdate;
                    mainGroups.computeIfAbsent(key, k -> new ArrayList<>()).add(r);
                }

                double grandTotal = 0;

                // Step 3: Render table
                for (Map.Entry<String, List<Row>> outer : mainGroups.entrySet()) {
                    List<Row> subList = outer.getValue();
                    int mainRowspan = subList.size();
                    boolean firstOuter = true;

                    // Step 3a: Further group within by reqno + allotdate + itemtype
                    Map<String, List<Row>> subGroups = new LinkedHashMap<>();
                    for (Row r : subList) {
                        String subKey = r.reqno + "|" + r.allotdate + "|" + r.itemtype;
                        subGroups.computeIfAbsent(subKey, k -> new ArrayList<>()).add(r);
                    }

                    for (Map.Entry<String, List<Row>> inner : subGroups.entrySet()) {
                        List<Row> group = inner.getValue();
                        int rowspan = group.size();
                        boolean firstInner = true;

                        double totalCount = 0;
                        for (Row r : group) totalCount += r.count;
                        grandTotal += totalCount;

                        for (Row r : group) {
        %>
            <tr>
                
                <% if (firstOuter) { %>
                    <td rowspan="<%= mainRowspan %>"><%= r.requestedby %></td>
                    <td rowspan="<%= mainRowspan %>"><%= r.reqdate %></td>
                <% } %>
                <% if (firstInner) { %>
                    <td rowspan="<%= rowspan %>"><%= r.reqno %></td>
                    <td rowspan="<%= rowspan %>"><%= r.allotdate %></td>
                <% } %>
                <td><%= r.itemname %></td>
                <% if (firstInner) { %>
                    <td rowspan="<%= rowspan %>"><%= r.itemtype %></td>
                <% } %>
                <td><%= r.quantity %></td>
                <td><%= r.rate %></td>
                <% if (firstInner) { %>
                    <td rowspan="<%= rowspan %>"><%= String.format("%.2f", totalCount) %></td>
                <% } %>
                <td><%= r.allotcol %></td>
            </tr>
        <%
                            firstOuter = false;
                            firstInner = false;
                        }
                    }
                }
        %>
        </tbody>
        <tfoot>
            <tr>
                <td colspan="9" style="text-align:right;">Grand Total:</td>
                <td colspan="2"><%= String.format("%.2f", grandTotal) %></td>
            </tr>
        </tfoot>
        <%
            } catch (Exception e) {
                out.println("<tr><td colspan='11'>Error: " + e.getMessage() + "</td></tr>");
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
    </table>
</body>
</html>
