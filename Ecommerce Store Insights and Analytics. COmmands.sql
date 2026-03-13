USE final_project_ecommerce;

-- Questions:

-- 1 General Sales Insights
-- 1.1 What is the total revenue generated over the entire period?

SELECT SUM(OD.quantity * P.price) AS TOTAL_REVENUE
FROM orderdetails OD
JOIN products P ON P.ProductID = OD.ProductID;

-- 1.2 Revenue Excluding Returned Orders
SELECT SUM( OD.quantity * P.price) AS REVENUE_EXCLUDING_RETURNED
FROM orders  O 
JOIN orderdetails OD ON OD.OrderID = O.OrderID
JOIN products P ON P.ProductID = OD.ProductID
WHERE O.IsReturned  =  FALSE ;

-- 1.3 Total Revenue per Year / Month
SELECT YEAR(OrderDate) AS year,
		MONTH(OrderDate) AS month,
        SUM(OD.quantity * P.price) AS MONTHLYREVENUE
FROM Orders O
JOIN orderdetails OD ON OD.OrderID = O.OrderID
JOIN products P  ON P.ProductID = OD.ProductID
GROUP BY year , month
ORDER BY year , month;


-- 1.4 Revenue by Product / Category
SELECT ProductName , Category , SUM(OD.quantity * P.price) AS PRODUCT_REVENUE 
FROM orderdetails OD 
JOIN products P  ON P.ProductID = OD. ProductID
GROUP BY ProductName , Category
ORDER BY PRODUCT_REVENUE DESC;

-- 1.5 What is the average order value (AOV) across all orders?
SELECT AVG(TOTALORDERVALUE) AS  AVERAGEORDERVALUE
FROM (SELECT O.OrderID , SUM(OD.quantity * P.price) AS  TOTALORDERVALUE
			FROM Orders o 
			JOIN orderdetails OD  ON OD.OrderId = O.orderid
			JOIN products P ON P.ProductID = OD.ProductID
			GROUP BY OrderID) T;

-- 1.6 AOV per Year / Month
SELECT YEAR(OrderDate) AS YEAR,
		MONTH(OrderDate)AS MONTH,
		AVG(TOTALORDERVALUE) AS  AVERAGEORDERVALUE
FROM (SELECT O.OrderID , O.OrderDate , SUM(OD.quantity * P.price) AS  TOTALORDERVALUE
			FROM Orders o 
			JOIN orderdetails OD  ON OD.OrderId = O.orderid
			JOIN products P ON P.ProductID = OD.ProductID
			GROUP BY OrderID) T
GROUP BY YEAR ,MONTH
ORDER BY YEAR , MONTH;


-- 1.7 What is the average order size by region?
SELECT RegionName, AVG(Total_Order_Size) AS average_Order_Size
FROM ( SELECT O.OrderID , C.RegionID, SUM(OD.quantity) AS Total_Order_Size
		FROM Orders O 
        JOIN customers C ON C.CustomerID = O.CustomerID
        JOIN OrderDetails OD ON OD.OrderID = O.ORderID
        GROUP BY O.OrderID  , C.RegionID) AS OrderSize
JOIN Regions R ON R.RegionID = OrderSize.RegionID
GROUP BY RegionName
ORDER BY average_Order_Size DESC ;


-- Customer Insights
-- 2 Who are the top 10 customers by total revenue spent?
SELECT C. CustomerID, CustomerName , SUM(OD.quantity * P.Price) AS TotalRevenue
FROM Customers C 
JOIN Orders O ON O.CustomerID = C.CustomerID
JOIN orderdetails OD ON OD.OrderID = O.OrderID
JOIN products P ON P.ProductID = OD.ProductID
GROUP BY  C.CustomerId , CustomerName
ORDER BY TotalRevenue DESC 
LIMIT 10;


-- 2.1 What is the repeat customer rate?
SELECT ROUND(COUNT(DISTINCT CASE WHEN OrderCount>1 THEN CustomerID END) / COUNT(DISTINCT CustomerID)) AS repeat_customer_rate
FROM(SELECT CustomerID , Count(OrderID) AS OrderCount
		FROM orders
		GROUP BY CustomerID) AS T;
        
        
--  2.2 What is the average time between two consecutive orders for the same customer Region-wise?
WITH RankOrders AS(
			SELECT o.CustomerID , O.OrderDate , C.RegionID,
				ROW_NUMBER () OVER (PARTITION BY O.CustomerID ORDER BY O.OrderDate) AS rn
			FROM Orders O
            JOIN customers C ON C.CustomerID = O.CustomerID
),
OrderPairs AS ( 
			SELECT curr.CustomerID , curr.RegionID ,DATEDIFF(curr.OrderDate, `Prev`.OrderDate )AS DaysBetween
            FROM RankOrders curr
            JOIN RankOrders `Prev` ON curr.CustomerId =  `Prev`.CustomerID AND curr.rn = `Prev`.rn + 1
),
RegionName As(
			SELECT CustomerID, RegionName , DaysBetween
            FROM OrderPairs OP
            JOIN Regions R ON R.RegionId  = OP.RegionID 
)
SELECT RegionName, ROUND(AVG(DaysBetween),2)  AS AVERAGEDAYSBETWEEN
FROM RegionName
GROUP BY RegionName
ORDER BY AVERAGEDAYSBETWEEN;



-- 2.3 Customer Segment (based on total spend)
--  Platinum: Total Spend > 1500
	--  Gold: 1000–1500
	-- Silver: 500–999
	-- Bronze: < 500
  WITH CustomerSpend AS(  
		SELECT O.CustomerID , SUM(OD.Quantity*P.Price) AS TotalSpend
		FROM Orders O
		JOIN Orderdetails OD ON OD.OrderID = O.OrderID
		JOIN Products P ON P.ProductID = OD.ProductID
		GROUP BY O.CustomerID
)
SELECT CustomerName,
		CASE 
			WHEN  TotalSpend > 1500 THEN "PLATINUM"
            WHEN  TotalSpend BETWEEN 1000 AND 1500 THEN "GOLD"
            WHEN  TotalSpend BETWEEN 500 AND 999 THEN "SILVER"
            WHEN  TotalSpend < 500 THEN "BRONZE" 
		END AS Segment 
FROM CustomerSpend CS
JOIN Customers C ON  C.CustomerID = CS.CustomerID;
    
-- 2.4 What is the customer lifetime value (CLV)?

SELECT C. CustomerID , C.CustomerName , SUM(OD.Quantity*P.Price) AS CLV
FROM Customers C
JOIN orders O ON o.CustomerID = C.CustomerID
JOIN Orderdetails OD ON OD.OrderID = O.OrderID
JOIN Products P ON P.ProductID = OD.productID
GROUP BY   C. CustomerID , C.CustomerName
ORDER BY CLV  DESC;


-- 3 Product & Order Insights
-- 3.1 What are the top 10 most sold products (by quantity)?
SELECT P.ProductID ,ProductName ,SUM(OD.Quantity ) As TotalQty
FROM  OrderDetails  OD
JOIN Products P ON P.ProductID = OD.ProductID
GROUP BY P.ProductID , ProductName 
ORDER BY TotalQty DESC
LIMIT  10;
-- 3.2 What are the top 10 most sold products (by revenue)?
SELECT P.ProductID ,ProductName ,SUM(OD.Quantity* P.Price ) As TotalRevenue
FROM  OrderDetails  OD
JOIN Products P ON P.ProductID = OD.ProductID
GROUP BY P.ProductID , ProductName 
ORDER BY  TotalRevenue DESC
LIMIT  10;

-- 3.3 Which products have the highest return rate?
 WITH SOLD AS(
		SELECT ProductID ,SUM(Quantity) AS TotalQty
        FROM Orderdetails 
        GROUP BY ProductID
),
Returned AS(
		SELECT ProductID ,SUM(Quantity) AS TotalQtyRETURN
        FROM Orderdetails OD
        JOIN ORDERS O ON O.OrderID = OD. OrderID
        WHERE isreturned =1
        GROUP BY ProductID
)
SELECT ProductName, ROUND((TotalQtyRETURN /TotalQty), 2) AS ReturnRate
FROM Products P 
JOIN SOLD S ON S.ProductID = P.ProductID
JOIN  Returned R ON R.ProductID = P.ProductID
 ORDER BY  ReturnRate DESC
LIMIT  10;
-- 3.4 Return Rate by Category

WITH SOLD AS(
		SELECT Category ,SUM(Quantity) AS TotalQty
        FROM Orderdetails OD
        JOIN Products P ON P.ProductID  = OD.ProductID
        GROUP BY Category
),
Returned AS(
		SELECT Category ,SUM(Quantity) AS TotalQtyRETURN
        FROM Orderdetails OD
        JOIN ORDERS O ON O.OrderID = OD. OrderID
         JOIN Products P ON P.ProductID  = OD.ProductID
        WHERE isreturned =1
        GROUP BY Category 
)
SELECT S.Category, ROUND((TotalQtyRETURN /TotalQty), 2) AS ReturnRate
FROM SOLD S  
JOIN  Returned R ON R.Category = S.Category
 ORDER BY  ReturnRate DESC
LIMIT  10;

-- 3.5 What is the average price of products per region?
SELECT RegionName , ROUND(SUM(Od.Quantity* P.Price) / SUM(OD.Quantity),2) AS AvgPrice
FROM Orders O 
JOIN Customers C ON C. CustomerID =O.CustomerID 
JOIN Regions R ON R.RegionId = C.RegionID
JOIN Orderdetails OD ON  OD.OrderID = O.OrderID
JOIN products P  ON P.ProductID = OD.ProductID
GROUP BY RegionName 
ORDER BY AvgPrice DESC;

-- 3.6 What is the sales trend for each product category?
SELECT DATE_FORMAT(OrderDate , "%Y-%m") As Period,  Category,  SUM(OD.Quantity * P.Price )AS REVENUE
FROM Orders O 
JOIN Orderdetails OD ON Od.OrderID = O.OrderID
JOIN Products P ON P.ProductID = OD.ProductID
GROUP BY  Period , Category 
ORDER BY Period , Category , REVENUE DESC ;


 -- 4 Temporal Trends
-- 4.1 What are the monthly sales trends over the past year?
SELECT  YEAR(OrderDate) AS `YEAR`,
		MONTH(OrderDate) AS `MONTH`,
        SUM(Od.Quantity * P.Price) AS Revenue
FROM Orders O 
JOIN OrderDetails OD ON OD.OrderID  = O.OrderID 
JOIN Products P ON P.ProductID = OD.ProductID
WHERE OrderDate >=  CURRENT_DATE() - INTERVAL 12 MONTH
GROUP BY `YEAR` , `MONTH`
ORDER BY `YEAR` , `MONTH`; 
-- 4.2 How does the average order value (AOV) change by month or week?
SELECT DATE_FORMAT(OrderDate , "%Y-%m") AS Period,
		ROUND(SUM(OD.Quantity*P.Price)/ COUNT(DISTINCT O.OrderID),2) AS  AOV
FROM Orders O 
JOIN orderdetails OD ON OD.OrderID = O.OrderID
JOIN Products P ON P.ProductID = OD.ProductID
GROUP BY Period 
ORDER BY Period;
-- 5 Regional Insights
-- 5.1 Which regions have the highest order volume and which have the lowest?
SELECT RegionName , COUNT(OrderID ) AS OrderVolume
FROM Orders O 
JOIN Customers c ON c.CustomerID = O.CustomerID
JOIN regions R ON R.RegionID  = C.RegionId
Group By  RegionName
Order BY OrderVolume DESC; 

-- 5.2 What is the revenue per region and how does it compare across different regions?
SELECT RegionName , SUM(OD.Quantity* P.Price ) AS TotalRevenue 
FROM Orders O 
JOIN Customers c ON c.CustomerID = O.CustomerID
JOIN regions R ON R.RegionID  = C.RegionId
JOIN orderdetails Od ON Od.OrderID = O.OrderID
JOIN products P ON P.ProductID = Od.ProductID
Group By  RegionName
Order BY TotalRevenue DESC;
-- 5.1+ 5.2 
WITH T1 AS(
		SELECT RegionName , COUNT(OrderID ) AS OrderVolume
		FROM Orders O 
		JOIN Customers c ON c.CustomerID = O.CustomerID
		JOIN regions R ON R.RegionID  = C.RegionId
		Group By  RegionName
		Order BY OrderVolume DESC
), 
T2 AS (
		SELECT RegionName , SUM(OD.Quantity* P.Price ) AS TotalRevenue 
		FROM Orders O 
		JOIN Customers c ON c.CustomerID = O.CustomerID
		JOIN regions R ON R.RegionID  = C.RegionId
		JOIN orderdetails Od ON Od.OrderID = O.OrderID
		JOIN products P ON P.ProductID = Od.ProductID
		Group By  RegionName
		Order BY TotalRevenue DESC
)
SELECT T1.RegionName ,  OrderVolume, TotalRevenue 
FROM T1
JOIN T2 ON T2. RegionName = T1.RegionName;


-- 6 Return & Refund Insights
-- 6.1 What is the overall return rate by product category?
SELECT  Category,
			ROUND(SUM(CASE WHEN IsReturned = 1 THEN 1 ELSE 0 END)/ COUNT(O.OrderId), 2) AS RetrnedRate
FROM ORders O 
JOIN orderdetails OD On OD. OrderID = O.OrderID 
JOIN Products P ON P.ProductID = OD.ProductID
GROUP BY category 
ORDER BY RetrnedRate DESC;



-- 6.2 What is the overall return rate by region?
SELECT  RegionName,
			ROUND(SUM(CASE WHEN IsReturned = 1 THEN 1 ELSE 0 END)/ COUNT(O.OrderId), 2) AS RetrnedRate
FROM ORders O 
JOIN Customers c On C. CustomerID = O.CustomerID 
JOIN Regions R  ON R.RegionID =  C.RegionID
GROUP BY RegionName 
ORDER BY RetrnedRate DESC;

-- 6.3 Which customers are making frequent returns?-- 
SELECT c. CustomerID , CustomerName , COUNT(O.OrderID)  AS ReturnCount
FROM Orders O 
JOIN customers C ON c.CustomerID = O.CustomerId
where Isreturned = 1
GROUP BY c.customerID , CustomerName
ORDER BY ReturnCount DESC
LIMIT 10;








