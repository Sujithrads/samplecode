<%@ page import="java.io.*, java.sql.*, java.text.SimpleDateFormat" %>
<%@ page import="java.util.List, java.util.ArrayList, java.util.Map, java.util.LinkedHashMap, java.util.Date" %>
<%@ page import="com.itextpdf.text.*, com.itextpdf.text.pdf.*" %>

<%
    // ==============================
    // 1️⃣  Generate dynamic filename
    // ==============================
    String divisionCode = "IPS08"; // you can make this dynamic (e.g., from session or request)
    SimpleDateFormat sdf = new SimpleDateFormat("MMMyyyy");
    String monthYear = sdf.format(new java.util.Date()).toLowerCase();
    String filename = divisionCode + monthYear + ".pdf"; // e.g. IPS08oct2025.pdf

    // ==============================
    // 2️⃣  Prepare save path
    // ==============================
    String billFolder = application.getRealPath("/bill/");
    File folder = new File(billFolder);
    if (!folder.exists()) folder.mkdirs();
    String filePath = billFolder + File.separator + filename;

    // ==============================
    // 3️⃣  Create the PDF file
    // ==============================
    Document document = new Document(PageSize.A4, 36, 36, 54, 54);
    try {
        PdfWriter writer = PdfWriter.getInstance(document, new FileOutputStream(filePath));
        document.open();

        // ---- Title ----
        Font titleFont = new Font(Font.FontFamily.HELVETICA, 16, Font.BOLD);
        Font headerFont = new Font(Font.FontFamily.HELVETICA, 10, Font.BOLD, BaseColor.WHITE);
        Font dataFont = new Font(Font.FontFamily.HELVETICA, 9, Font.NORMAL);
        Font smallFont = new Font(Font.FontFamily.HELVETICA, 8, Font.ITALIC, BaseColor.GRAY);

        Paragraph title = new Paragraph("Request Report (Allot Table)", titleFont);
        title.setAlignment(Element.ALIGN_CENTER);
        title.setSpacingAfter(20f);
        document.add(title);

        // ---- Table ----
        float[] columnWidths = {2.5f, 2f, 2f, 2f, 3f, 2f, 2f, 2f, 2f};
        PdfPTable table = new PdfPTable(columnWidths);
        table.setWidthPercentage(100);
        table.getDefaultCell().setBorderColor(new BaseColor(200, 200, 200)); // light grey borders

        String[] headers = {"Requested By", "Request Date", "Req No", "Allot Date",
                            "Item Names", "Item Type", "Quantities", "Rates", "Total"};

        for (String h : headers) {
            PdfPCell cell = new PdfPCell(new Phrase(h, headerFont));
            cell.setBackgroundColor(new BaseColor(0, 102, 204)); // blue header
            cell.setHorizontalAlignment(Element.ALIGN_CENTER);
            cell.setPadding(6f);
            cell.setBorderColor(new BaseColor(200, 200, 200)); // light grey
            table.addCell(cell);
        }

        // ---- Connect DB ----
        Connection conn = null;
        Statement stmt = null;
        ResultSet rs = null;

        class Row {
            String reqno, requestedby, reqdate, allotdate, itemname, itemtype;
            int quantity;
            double rate, count;
        }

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

            // ---- Group Data ----
            Map<String, List<Row>> groupedData = new LinkedHashMap<>();
            for (Row r : allRows) {
                String key = r.requestedby + "|" + r.reqdate + "|" + r.reqno + "|" + r.allotdate + "|" + r.itemtype;
                groupedData.computeIfAbsent(key, k -> new ArrayList<>()).add(r);
            }

            double grandTotal = 0;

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
                        items.append("\n");
                        qty.append("\n");
                        rate.append("\n");
                    }
                }
                grandTotal += totalCount;

                BaseColor border = new BaseColor(200, 200, 200);

                PdfPCell[] dataCells = {
                    new PdfPCell(new Phrase(first.requestedby, dataFont)),
                    new PdfPCell(new Phrase(first.reqdate, dataFont)),
                    new PdfPCell(new Phrase(first.reqno, dataFont)),
                    new PdfPCell(new Phrase(first.allotdate, dataFont)),
                    new PdfPCell(new Phrase(items.toString(), dataFont)),
                    new PdfPCell(new Phrase(first.itemtype, dataFont)),
                    new PdfPCell(new Phrase(qty.toString(), dataFont)),
                    new PdfPCell(new Phrase(rate.toString(), dataFont)),
                    new PdfPCell(new Phrase(String.format("%.2f", totalCount), dataFont))
                };

                for (PdfPCell c : dataCells) {
                    c.setPadding(5f);
                    c.setBorderColor(border);
                    table.addCell(c);
                }
            }

            // ---- Grand Total Row ----
            PdfPCell totalLabel = new PdfPCell(new Phrase("Grand Total", new Font(Font.FontFamily.HELVETICA, 10, Font.BOLD)));
            totalLabel.setColspan(8);
            totalLabel.setHorizontalAlignment(Element.ALIGN_RIGHT);
            totalLabel.setBackgroundColor(new BaseColor(245, 245, 245));
            totalLabel.setBorderColor(new BaseColor(200, 200, 200));
            table.addCell(totalLabel);

            PdfPCell totalValue = new PdfPCell(new Phrase(String.format("%.2f", grandTotal), dataFont));
            totalValue.setHorizontalAlignment(Element.ALIGN_RIGHT);
            totalValue.setBorderColor(new BaseColor(200, 200, 200));
            table.addCell(totalValue);

            document.add(table);

        } catch (Exception e) {
            document.add(new Paragraph("Error: " + e.getMessage()));
            e.printStackTrace();
        } finally {
            if (rs != null) rs.close();
            if (stmt != null) stmt.close();
            if (conn != null) conn.close();
        }

        document.add(new Paragraph("\nGenerated on: " + new Date(), smallFont));

        document.close();
        writer.close();

    } catch (Exception e) {
        e.printStackTrace();
    }
%>

<!-- ==============================
     4️⃣  Preview & Print Section
============================== -->
<!DOCTYPE html>
<html>
<head>
    <title>PDF Preview</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            text-align: center;
            background: #f4f4f4;
            padding: 20px;
        }
        iframe {
            width: 90%;
            height: 90vh;
            border: 1px solid #ccc;
            background: white;
        }
        button {
            background: #007bff;
            color: white;
            padding: 10px 20px;
            border: none;
            border-radius: 5px;
            margin-top: 15px;
            cursor: pointer;
        }
        button:hover {
            background: #0056b3;
        }
    </style>
</head>
<body>
    <h2>PDF Preview: <%= filename %></h2>
    <iframe src="<%= request.getContextPath() + "/bill/" + filename %>"></iframe><br>
    <button onclick="document.querySelector('iframe').contentWindow.print()">Print</button>
</body>
</html>
