<%@ page import="java.io.*, java.sql.*" %>
<%@ page import="java.util.List, java.util.ArrayList, java.util.Map, java.util.LinkedHashMap" %>
<%@ page import="com.itextpdf.text.*, com.itextpdf.text.pdf.*" %>

<%
    response.setContentType("application/pdf");
    response.setHeader("Content-Disposition", "inline; filename=Request_Report.pdf");

    Document document = new Document(PageSize.A4, 36, 36, 54, 54); // A4 size with margins
    try {
        PdfWriter writer = PdfWriter.getInstance(document, response.getOutputStream());
        document.open();

        // ====== HEADER SECTION ======
        Font titleFont = new Font(Font.FontFamily.HELVETICA, 16, Font.BOLD);
        Font headerFont = new Font(Font.FontFamily.HELVETICA, 10, Font.BOLD, BaseColor.WHITE);
        Font dataFont = new Font(Font.FontFamily.HELVETICA, 9, Font.NORMAL);

        Paragraph title = new Paragraph("Request Report (Allot Table)", titleFont);
        title.setAlignment(Element.ALIGN_CENTER);
        title.setSpacingAfter(20f);
        document.add(title);

        // ====== TABLE SETUP ======
        float[] columnWidths = {2.5f, 2f, 2f, 2f, 3f, 2f, 2f, 2f, 2f};
        PdfPTable table = new PdfPTable(columnWidths);
        table.setWidthPercentage(100);

        String[] headers = {"Requested By", "Request Date", "Req No", "Allot Date",
                            "Item Names", "Item Type", "Quantities", "Rates", "Total"};

        for (String h : headers) {
            PdfPCell cell = new PdfPCell(new Phrase(h, headerFont));
            cell.setBackgroundColor(new BaseColor(0, 102, 204)); // Professional blue
            cell.setHorizontalAlignment(Element.ALIGN_CENTER);
            cell.setPadding(6f);
            table.addCell(cell);
        }

        // ====== CONNECT TO DATABASE ======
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
            conn = DriverManager.getConnection(
                "jdbc:mysql://localhost:3306/suji",
                "root",
                "manager"
            );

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

            // ====== GROUP DATA ======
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

                table.addCell(new Phrase(first.requestedby, dataFont));
                table.addCell(new Phrase(first.reqdate, dataFont));
                table.addCell(new Phrase(first.reqno, dataFont));
                table.addCell(new Phrase(first.allotdate, dataFont));
                table.addCell(new Phrase(items.toString(), dataFont));
                table.addCell(new Phrase(first.itemtype, dataFont));
                table.addCell(new Phrase(qty.toString(), dataFont));
                table.addCell(new Phrase(rate.toString(), dataFont));
                table.addCell(new Phrase(String.format("%.2f", totalCount), dataFont));
            }

            // ====== GRAND TOTAL ROW ======
            PdfPCell totalLabel = new PdfPCell(new Phrase("Grand Total", headerFont));
            totalLabel.setColspan(8);
            totalLabel.setHorizontalAlignment(Element.ALIGN_RIGHT);
            totalLabel.setBackgroundColor(new BaseColor(230, 230, 230));
            totalLabel.setPadding(5f);
            table.addCell(totalLabel);

            PdfPCell totalValue = new PdfPCell(new Phrase(String.format("%.2f", grandTotal), dataFont));
            totalValue.setHorizontalAlignment(Element.ALIGN_RIGHT);
            totalValue.setPadding(5f);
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

        // ====== FOOTER ======
        document.add(new Paragraph("\nGenerated on: " + new java.util.Date(),
                new Font(Font.FontFamily.HELVETICA, 8, Font.ITALIC, BaseColor.GRAY)));

        document.close();
        writer.close();

    } catch (Exception e) {
        e.printStackTrace();
    }
%>
