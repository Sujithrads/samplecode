<%@ page import="java.io.*, java.util.*, java.text.*" %>
<%@ page import="com.itextpdf.text.*" %>
<%@ page import="com.itextpdf.text.pdf.*" %>
<%@ page import="java.sql.*, java.time.format.DateTimeFormatter, java.time.LocalDate" %>
<%
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    
    try {
        // Database connection
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection("jdbc:mysql://localhost:3306/yourdb", "root", "manager");
        
        //String reqno = request.getParameter("reqno");
        String reqno="1001";
        String divisionCode = "D1";
        String approverCode = "A1";
        
        if (reqno == null) {
            out.println("Error: Request number is required");
            return;
        }

        // Generate filename
        LocalDate currentDate = LocalDate.now();
        String month = currentDate.format(DateTimeFormatter.ofPattern("MMM")).toLowerCase();
        String year = currentDate.format(DateTimeFormatter.ofPattern("yyyy"));
        String fileName = divisionCode + approverCode + month + year + ".pdf";
        String billFolder = getServletContext().getRealPath("/bills");
        
        // Create bills folder
        File folder = new File(billFolder);
        if (!folder.exists()) {
            folder.mkdirs();
        }
        
        String filePath = billFolder + File.separator + fileName;
        
        // Create PDF document
        Document document = new Document();
        PdfWriter.getInstance(document, new FileOutputStream(filePath));
        document.open();
        
        // Add title
        Font titleFont = new Font(Font.FontFamily.HELVETICA, 18, Font.BOLD);
        Paragraph title = new Paragraph("BILL INVOICE", titleFont);
        title.setAlignment(Element.ALIGN_CENTER);
        title.setSpacingAfter(20);
        document.add(title);
        
        // Get order data
        String sql = "SELECT rd.dishname, rd.quantity, rd.rate, rd.total_rate, " +
                    "r.reqno, r.customer_name, r.order_date " +
                    "FROM request_dishes rd " +
                    "JOIN requests r ON rd.reqno = r.reqno " +
                    "WHERE r.reqno = ?";
        
        pstmt = conn.prepareStatement(sql);
        pstmt.setString(1, reqno);
        rs = pstmt.executeQuery();
        
        // Create table for items
        PdfPTable table = new PdfPTable(4);
        table.setWidthPercentage(100);
        
        // Add table headers
        table.addCell(createCell("Dish Name", true));
        table.addCell(createCell("Quantity", true));
        table.addCell(createCell("Rate", true));
        table.addCell(createCell("Total", true));
        
        float grandTotal = 0;
        while (rs.next()) {
            table.addCell(createCell(rs.getString("dishname"), false));
            table.addCell(createCell(rs.getString("quantity"), false));
            table.addCell(createCell("₹" + rs.getString("rate"), false));
            table.addCell(createCell("₹" + rs.getString("total_rate"), false));
            grandTotal += rs.getFloat("total_rate");
        }
        
        document.add(table);
        
        // Add grand total
        Paragraph total = new Paragraph("Grand Total: ₹" + grandTotal, titleFont);
        total.setAlignment(Element.ALIGN_RIGHT);
        document.add(total);
        
        document.close();
        
        out.println("<h3>PDF Bill Generated Successfully!</h3>");
        out.println("<p>File: " + fileName + "</p>");
        out.println("<a href='bills/" + fileName + "' target='_blank'>Download PDF</a>");
        
    } catch (Exception e) {
        e.printStackTrace();
        out.println("<h3>Error generating PDF: " + e.getMessage() + "</h3>");
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }
%>

<%!
    // Simple cell creation method
    private PdfPCell createCell(String text, boolean isHeader) {
        Font font = isHeader ? 
            new Font(Font.FontFamily.HELVETICA, 12, Font.BOLD) :
            new Font(Font.FontFamily.HELVETICA, 10, Font.NORMAL);
        
        PdfPCell cell = new PdfPCell(new Phrase(text, font));
        cell.setPadding(5);
        if (isHeader) {
            cell.setBackgroundColor(BaseColor.LIGHT_GRAY);
        }
        return cell;
    }
%>