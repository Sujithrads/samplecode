<%@ page import="java.sql.*, java.util.*, java.io.*, java.text.SimpleDateFormat" %>
<%@ page import="com.itextpdf.text.*, com.itextpdf.text.pdf.*" %>
<!DOCTYPE html>
<html>
<head>
    <title>Generate Request Report PDF</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            text-align: center;
            margin: 40px;
            background-color: #f8f9fa;
        }
        h2 {
            color: #007BFF;
        }
        button {
            padding: 10px 20px;
            font-size: 16px;
            background-color: #007BFF;
            border: none;
            color: white;
            border-radius: 5px;
            cursor: pointer;
            margin-top: 15px;
        }
        button:hover {
            background-color: #0056b3;
        }
    </style>
</head>
<body>

<%
    String divisionCode = "isp08";
    String approverCode = "nr2o16";
    String monthYear = new SimpleDateFormat("MMM_yyyy").format(new java.util.Date());
    String fileName = divisionCode + "_" + approverCode + "_" + monthYear + ".pdf";

    String appPath = application.getRealPath("/");
    String billFolder = appPath + "bill";
    File dir = new File(billFolder);
    if (!dir.exists()) dir.mkdirs();

    String pdfPath = billFolder + File.separator + fileName;
    double grandTotal = 0;

    Connection conn = null;
    Statement stmt = null;
    ResultSet rs = null;

    class Row {
        int quantity;
        double rate, count;
        String reqno, requestedby, reqdate, allotdate, itemname, itemtype, allotcol;
    }

    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection("jdbc:mysql://localhost:3306/suji", "root", "manager");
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

        // Step 3: Create PDF
        Document doc = new Document(PageSize.A4.rotate(), 36, 36, 50, 36);
        PdfWriter.getInstance(doc, new FileOutputStream(pdfPath));
        doc.open();

        // Header
        Font titleFont = new Font(Font.FontFamily.HELVETICA, 18, Font.BOLD, new BaseColor(0, 102, 204));
        Paragraph title = new Paragraph("REQUEST REPORT", titleFont);
        title.setAlignment(Element.ALIGN_CENTER);
        doc.add(title);
        doc.add(new Paragraph("Division: " + divisionCode.toUpperCase() + "   |   Approver: " + approverCode.toUpperCase() + "   |   Month: " + monthYear));
        doc.add(new Paragraph(" "));
        
        // Table Setup
        PdfPTable table = new PdfPTable(10);
        table.setWidthPercentage(100);
        table.setWidths(new float[]{10,10,10,10,15,10,7,7,10,11});

        Font headerFont = new Font(Font.FontFamily.HELVETICA, 11, Font.BOLD, BaseColor.WHITE);
        BaseColor headerBg = new BaseColor(0, 102, 204);
        String[] headers = {"Requested By","Request Date","Request No","Allotment Date","Item Name","Item Type","Quantity","Rate","Count","Allot Col"};
        for (String h : headers) {
            PdfPCell cell = new PdfPCell(new Phrase(h, headerFont));
            cell.setBackgroundColor(headerBg);
            cell.setHorizontalAlignment(Element.ALIGN_CENTER);
            table.addCell(cell);
        }

        Font dataFont = new Font(Font.FontFamily.HELVETICA, 10);
        Font boldFont = new Font(Font.FontFamily.HELVETICA, 10, Font.BOLD);

        // Step 4: Fill grouped data
        for (Map.Entry<String, List<Row>> outer : mainGroups.entrySet()) {
            List<Row> subList = outer.getValue();
            int mainRowspan = subList.size();
            boolean firstOuter = true;

            // Subgroup within reqno + allotdate + itemtype
            Map<String, List<Row>> subGroups = new LinkedHashMap<>();
            for (Row r : subList) {
                String subKey = r.reqno + "|" + r.allotdate + "|" + r.itemtype;
                subGroups.computeIfAbsent(subKey, k -> new ArrayList<>()).add(r);
            }

            for (Map.Entry<String, List<Row>> inner : subGroups.entrySet()) {
                List<Row> group = inner.getValue();
                boolean firstInner = true;
                double totalCount = 0;
                for (Row r : group) totalCount += r.count;
                grandTotal += totalCount;

                for (Row r : group) {
                    if (firstOuter) {
                        PdfPCell cell1 = new PdfPCell(new Phrase(r.requestedby, dataFont));
                        cell1.setRowspan(mainRowspan);
                        cell1.setVerticalAlignment(Element.ALIGN_MIDDLE);
                        table.addCell(cell1);

                        PdfPCell cell2 = new PdfPCell(new Phrase(r.reqdate, dataFont));
                        cell2.setRowspan(mainRowspan);
                        cell2.setVerticalAlignment(Element.ALIGN_MIDDLE);
                        table.addCell(cell2);
                    }
                    if (firstInner) {
                        PdfPCell c3 = new PdfPCell(new Phrase(r.reqno, dataFont));
                        c3.setRowspan(group.size());
                        table.addCell(c3);

                        PdfPCell c4 = new PdfPCell(new Phrase(r.allotdate, dataFont));
                        c4.setRowspan(group.size());
                        table.addCell(c4);
                    }

                    table.addCell(new Phrase(r.itemname, dataFont));

                    if (firstInner) {
                        PdfPCell c6 = new PdfPCell(new Phrase(r.itemtype, dataFont));
                        c6.setRowspan(group.size());
                        table.addCell(c6);
                    }

                    table.addCell(new Phrase(String.valueOf(r.quantity), dataFont));
                    table.addCell(new Phrase(String.format("%.2f", r.rate), dataFont));

                    if (firstInner) {
                        PdfPCell c9 = new PdfPCell(new Phrase(String.format("%.2f", totalCount), boldFont));
                        c9.setRowspan(group.size());
                        c9.setHorizontalAlignment(Element.ALIGN_RIGHT);
                        table.addCell(c9);
                    }

                    table.addCell(new Phrase(r.allotcol, dataFont));

                    firstOuter = false;
                    firstInner = false;
                }
            }
        }

        // Grand Total Row
        PdfPCell totalLabel = new PdfPCell(new Phrase("Grand Total", boldFont));
        totalLabel.setColspan(8);
        totalLabel.setHorizontalAlignment(Element.ALIGN_RIGHT);
        table.addCell(totalLabel);

        PdfPCell totalValue = new PdfPCell(new Phrase(String.format("%.2f", grandTotal), boldFont));
        totalValue.setColspan(2);
        totalValue.setHorizontalAlignment(Element.ALIGN_CENTER);
        table.addCell(totalValue);

        doc.add(table);
        doc.close();

        out.println("<h2>PDF generated successfully!</h2>");
        String relativePath = request.getContextPath() + "/bill/" + fileName;
%>
        <iframe src="<%= relativePath %>" width="100%" height="600px"></iframe>
        <br>
        <button onclick="window.open('<%= relativePath %>', '_blank');">Open PDF</button>
        <button onclick="window.open('<%= relativePath %>', '_blank').print();">Print PDF</button>
<%
    } catch (Exception e) {
        out.println("<p style='color:red;'>Error: " + e.getMessage() + "</p>");
        e.printStackTrace();
    } finally {
        try {
            if (rs != null) rs.close();
            if (stmt != null) stmt.close();
            if (conn != null) conn.close();
        } catch (SQLException ex) { ex.printStackTrace(); }
    }
%>

</body>
</html>
