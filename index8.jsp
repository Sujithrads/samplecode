<%@ page import="java.io.*, java.sql.*, java.text.SimpleDateFormat" %>
<%@ page import="java.util.List, java.util.ArrayList, java.util.Map, java.util.LinkedHashMap, java.util.Date" %>

<%
    // =====   Generate dynamic filename =====
    String divisionCode = "IPS08";
    SimpleDateFormat sdf = new SimpleDateFormat("MMMyyyy");
    String monthYear = sdf.format(new java.util.Date()).toLowerCase();
    String filename = divisionCode + monthYear + ".html"; // Example: IPS08oct2025.html

    // ===== 2️⃣  File save path =====
    String billFolder = application.getRealPath("/bill/");
    File folder = new File(billFolder);
    if (!folder.exists()) folder.mkdirs();
    String filePath = billFolder + File.separator + filename;

    // ===== 3️⃣  Build HTML content =====
    StringBuilder html = new StringBuilder();

    html.append("<!DOCTYPE html>");
    html.append("<html><head><meta charset='UTF-8'><title>Request Report</title>");
    html.append("<style>");
    html.append("body { font-family: Arial, sans-serif; background:#f8f9fa; margin:40px; }");
    html.append("h2 { text-align:center; }");
    html.append("table { width:100%; border-collapse:collapse; background:white; box-shadow:0 2px 8px rgba(0,0,0,0.1); }");
    html.append("th, td { border:1px solid #ccc; padding:8px; text-align:center; }");
    html.append("th { background-color:#e9ecef; color:black; font-weight:bold; }"); // Light grey header
    html.append("td.num { text-align:left; }"); // Left align for qty, rate, total
    html.append("tr:nth-child(even) { background-color:#f2f2f2; }");
    html.append("tfoot td { font-weight:bold; background:#e9ecef; }");
    html.append("button { margin-top:20px; padding:10px 25px; background:#007bff; color:white; border:none; border-radius:5px; cursor:pointer; }");
    html.append("button:hover { background:#0056b3; }");
    html.append("</style></head><body>");
    html.append("<h2>Request Report (Allot Table)</h2>");
    html.append("<table>");
    html.append("<thead><tr>");
    html.append("<th>Requested By</th><th>Request Date</th><th>Req No</th><th>Allot Date</th>");
    html.append("<th>Item Names</th><th>Item Type</th><th>Quantity</th><th>Rate</th><th>Total</th>");
    html.append("</tr></thead><tbody>");

    // ===== 4️⃣  Database section =====
    Connection conn = null;
    Statement stmt = null;
    ResultSet rs = null;

    class Row {
        String reqno, requestedby, reqdate, allotdate, itemname, itemtype;
        int quantity;
        double rate, count;
    }

    double grandTotal = 0;
    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection("jdbc:mysql://localhost:3306/suji", "root", "manager");
        stmt = conn.createStatement();
        String sql = "SELECT * FROM allot ORDER BY requestedby, reqdate, reqno, allotdate, itemtype";
        rs = stmt.executeQuery(sql);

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
            allRows.add(r);
        }

        // Group by requestedby + reqdate + reqno + allotdate + itemtype
        Map<String, List<Row>> groupedData = new LinkedHashMap<>();
        for (Row r : allRows) {
            String key = r.requestedby + "|" + r.reqdate + "|" + r.reqno + "|" + r.allotdate + "|" + r.itemtype;
            groupedData.computeIfAbsent(key, k -> new ArrayList<>()).add(r);
        }

        for (Map.Entry<String, List<Row>> entry : groupedData.entrySet()) {
            List<Row> group = entry.getValue();
            Row first = group.get(0);

            StringBuilder items = new StringBuilder();
            StringBuilder qty = new StringBuilder();
            StringBuilder rate = new StringBuilder();
            double totalCount = 0;

            for (int i = 0; i < group.size(); i++) {
                Row r = group.get(i);
                items.append(r.itemname);
                qty.append(r.quantity);
                rate.append(String.format("%.2f", r.rate));
                totalCount += r.count;

                if (i < group.size() - 1) {
                    items.append("<br>");
                    qty.append("<br>");
                    rate.append("<br>");
                }
            }

            grandTotal += totalCount;

            html.append("<tr>");
            html.append("<td>").append(first.requestedby).append("</td>");
            html.append("<td>").append(first.reqdate).append("</td>");
            html.append("<td>").append(first.reqno).append("</td>");
            html.append("<td>").append(first.allotdate).append("</td>");
            html.append("<td>").append(items).append("</td>");
            html.append("<td>").append(first.itemtype).append("</td>");
            html.append("<td class='num'>").append(qty).append("</td>");
            html.append("<td class='num'>").append(rate).append("</td>");
            html.append("<td class='num'>").append(String.format("%.2f", totalCount)).append("</td>");
            html.append("</tr>");
        }

    } catch (Exception e) {
        html.append("<tr><td colspan='9' style='color:red;'>Error: " + e.getMessage() + "</td></tr>");
    } finally {
        if (rs != null) rs.close();
        if (stmt != null) stmt.close();
        if (conn != null) conn.close();
    }

    html.append("</tbody>");
    html.append("<tfoot><tr>");
    html.append("<td colspan='8' style='text-align:right;'>Grand Total:</td>");
    html.append("<td class='num'>").append(String.format("%.2f", grandTotal)).append("</td>");
    html.append("</tr></tfoot></table>");
    html.append("<p style='text-align:right;margin-top:10px;color:#666;'>Generated on: " + new Date() + "</p>");
    html.append("<div style='text-align:center;'><button onclick='window.print()'>Print</button></div>");
    html.append("</body></html>");

    // ===== 5️⃣  Save the HTML to /bill/ folder =====
    try (FileWriter fw = new FileWriter(filePath)) {
        fw.write(html.toString());
    } catch (Exception e) {
        out.println("<p style='color:red;'>Failed to save file: " + e.getMessage() + "</p>");
    }

    // ===== 6️⃣  Show the same HTML on screen =====
    out.println(html.toString());
%>
