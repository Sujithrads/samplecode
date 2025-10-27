<html>
<head>
    <title>Order Details</title>
    <style>
        table { border-collapse: collapse; width: 100%; margin: 20px 0; }
        th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
        th { background-color: #f2f2f2; }
        .reqno { background-color: #e8f4f8; font-weight: bold; }
    </style>
</head>
<body>
    <h2>Order Details</h2>
    
    <table>
        <tr>
            <th>Req No</th>
            <th>Dish Name</th>
            <th>Quantity</th>
            <th>Rate</th>
            <th>Total</th>
            <th>Grand Total</th>
        </tr>
        
        <!-- For reqno 1001 -->
        <tr>
            <td class="reqno" rowspan="3">1001</td>
            <td>Pizza</td>
            <td>2</td>
            <td>45.00</td>
            <td>90.00</td>
            <td class="reqno" rowspan="3">185.00</td>
        </tr>
        <tr>
            <td>Pasta</td>
            <td>1</td>
            <td>35.00</td>
            <td>35.00</td>
        </tr>
        <tr>
            <td>Salad</td>
            <td>3</td>
            <td>20.00</td>
            <td>60.00</td>
        </tr>
        
        <!-- For reqno 1002 -->
        <tr>
            <td class="reqno" rowspan="2">1002</td>
            <td>Burger</td>
            <td>2</td>
            <td>30.00</td>
            <td>60.00</td>
            <td class="reqno" rowspan="2">75.00</td>
        </tr>
        <tr>
            <td>Fries</td>
            <td>1</td>
            <td>15.00</td>
            <td>15.00</td>
        </tr>
    </table>
</body>
</html>