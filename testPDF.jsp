<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="com.itextpdf.text.Document, com.itextpdf.text.Paragraph, com.itextpdf.text.pdf.PdfWriter" %>
<%@ page import="java.io.*" %>
<%
try {
    String filePath = application.getRealPath("/") + "test.pdf";
    Document document = new Document();
    PdfWriter.getInstance(document, new FileOutputStream(filePath));
    document.open();
    document.add(new Paragraph("Hello World - PDF Test"));
    document.close();
    
    out.println("PDF created successfully at: " + filePath);
} catch (Exception e) {
    out.println("Error: " + e.getMessage());
    e.printStackTrace();
}
%>