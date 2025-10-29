<%@ page import="java.io.*, java.sql.*, java.util.*, com.itextpdf.html2pdf.HtmlConverter,java.text.SimpleDateFormat" %>
<%
    String divisionCode = "IPS08";
    SimpleDateFormat sdf = new SimpleDateFormat("MMMyyyy");
    String monthYear = sdf.format(new java.util.Date()).toLowerCase();
    String pdfFileName = divisionCode + monthYear + ".pdf";

    String billFolder = application.getRealPath("/bill/");
    File folder = new File(billFolder);
    if (!folder.exists()) folder.mkdirs();
    String pdfFilePath = billFolder + File.separator + pdfFileName;

    // Build HTML content as before
    StringBuilder html = new StringBuilder();
    html.append("<!DOCTYPE html><html><head><meta charset='UTF-8'><title>Request Report</title>");
    html.append("<style>body{font-family:Arial;} table{width:100%;border-collapse:collapse;} th,td{border:1px solid #ccc;padding:8px;text-align:center;} th{background:#e9ecef;} tr:nth-child(even){background:#f2f2f2;}</style></head><body>");
    html.append("<h2>Request Report</h2><table><thead><tr><th>Requested By</th><th>Request Date</th><th>Req No</th><th>Allot Date</th><th>Item Names</th><th>Item Type</th><th>Quantity</th><th>Rate</th><th>Total</th></tr></thead><tbody>");

    // Database code to fetch rows (same as your JSP)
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
        rs = stmt.executeQuery("SELECT * FROM allot ORDER BY requestedby, reqdate, reqno, allotdate, itemtype");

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

        // Grouping logic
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
                if (i < group.size() - 1) { items.append("<br>"); qty.append("<br>"); rate.append("<br>"); }
            }

            grandTotal += totalCount;

            html.append("<tr><td>").append(first.requestedby).append("</td>");
            html.append("<td>").append(first.reqdate).append("</td>");
            html.append("<td>").append(first.reqno).append("</td>");
            html.append("<td>").append(first.allotdate).append("</td>");
            html.append("<td>").append(items).append("</td>");
            html.append("<td>").append(first.itemtype).append("</td>");
            html.append("<td>").append(qty).append("</td>");
            html.append("<td>").append(rate).append("</td>");
            html.append("<td>").append(String.format("%.2f", totalCount)).append("</td></tr>");
        }

    } catch (Exception e) {
        html.append("<tr><td colspan='9' style='color:red;'>Error: ").append(e.getMessage()).append("</td></tr>");
    } finally {
        if (rs != null) rs.close();
        if (stmt != null) stmt.close();
        if (conn != null) conn.close();
    }

    html.append("</tbody><tfoot><tr><td colspan='8' style='text-align:right;'>Grand Total:</td><td>").append(String.format("%.2f", grandTotal)).append("</td></tr></tfoot>");
    html.append("</table></body></html>");

    // Convert HTML to PDF
    try {
        HtmlConverter.convertToPdf(html.toString(), new FileOutputStream(pdfFilePath));
    } catch (Exception e) {
        out.println("<p style='color:red;'>PDF generation failed: " + e.getMessage() + "</p>");
    }

    // Provide link or embed PDF for printing
    out.println("<h3>Report Generated</h3>");
    out.println("<a href='bill/" + pdfFileName + "' target='_blank'><button>View / Print PDF</button></a>");
%>
