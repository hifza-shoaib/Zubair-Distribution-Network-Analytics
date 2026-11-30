USE ZDN_Project_DB;
GO
--


SELECT OrderID, COUNT(*) AS TotalRows
FROM Orders
GROUP BY OrderID
HAVING COUNT(*) > 1;

--A1 — Duplicate Orders delete karein
WITH DuplicateOrders AS
(
    SELECT *,
        ROW_NUMBER() OVER
        (
            PARTITION BY OrderID
            ORDER BY RowID
        ) AS rn
    FROM Orders
)
DELETE FROM DuplicateOrders
WHERE rn > 1;
--Verification
    SELECT
    COUNT(*) AS TotalOrders,
    COUNT(DISTINCT OrderID) AS UniqueOrders
FROM Orders;
--A2 — OrderLines ki duplicate cleaning
SELECT
    OrderLineID,
    COUNT(*) AS TotalRows
FROM OrderLines
GROUP BY OrderLineID
HAVING COUNT(*) > 1;

WITH DuplicateOrderLines AS
(
    SELECT *,
        ROW_NUMBER() OVER
        (
            PARTITION BY OrderLineID
            ORDER BY RowID
        ) AS rn
    FROM OrderLines
)
DELETE FROM DuplicateOrderLines
WHERE rn > 1;

--Verification
SELECT
    COUNT(*) AS TotalOrderLines,
    COUNT(DISTINCT OrderLineID) AS UniqueOrderLines
FROM OrderLines;
--A3 — OrderDateText ko DATE mein convert karna
SELECT TOP 5
    OrderDateText
FROM Orders;
--New column ADD
ALTER TABLE Orders
ADD OrderDate DATE;
UPDATE Orders
SET OrderDate = CONVERT(DATE, OrderDateText, 106);
--Verification
SELECT TOP 10
    OrderDateText,
    OrderDate
FROM Orders;
--A4 — Products ke NULL UnitCost fill karna

SELECT COUNT(*) AS NullUnitCost
FROM Products
WHERE UnitCost IS NULL;

--A4 — Category-wise average UnitCost
SELECT
    PC.CategoryName,
    ROUND(AVG(P.UnitCost), 2) AS AverageUnitCost
FROM Products P
INNER JOIN ProductCategories PC
    ON P.CategoryID = PC.CategoryID
WHERE P.UnitCost IS NOT NULL
GROUP BY PC.CategoryName;

-- 8 NULL UnitCost fill karna
UPDATE P
SET UnitCost =
(
    SELECT ROUND(AVG(P2.UnitCost), 2)
    FROM Products P2
    WHERE P2.CategoryID = P.CategoryID
      AND P2.UnitCost IS NOT NULL
)
FROM Products P
WHERE P.UnitCost IS NULL;

--Final verification
SELECT COUNT(*) AS NullUnitCost
FROM Products
WHERE UnitCost IS NULL;

--A5 — RetailerName ko standardize karna
SELECT TOP 15
    RetailerName
FROM Retailers;

--update

UPDATE Retailers
SET RetailerName = 'Al-Madina Store 53'
WHERE RetailerName = 'AL-MADINA STORE 53';

--final verification
SELECT DISTINCT RetailerName
FROM Retailers
ORDER BY RetailerName;

--Part B Reporting View
--B1 — vw_OrderLineDetail
SELECT TABLE_NAME, COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME IN
(
    'Orders',
    'OrderLines',
    'Retailers',
    'Distributors',
    'Cities',
    'Regions',
    'Products',
    'ProductCategories',
    'Suppliers'
)
ORDER BY TABLE_NAME, ORDINAL_POSITION;

--B1 — Create View: vw_OrderLineDetail
CREATE VIEW dbo.vw_OrderLineDetail
AS
SELECT
    O.OrderID,
    O.OrderDate,
    RG.RegionName,
    C.CityName,
    R.RetailerName,
    D.DistributorName,
    P.ProductID,
    P.ProductName,
    PC.CategoryName,
    S.SupplierName,
    S.Country AS SupplierCountry,
    OL.Quantity,
    OL.LineAmount

FROM OrderLines OL

INNER JOIN Orders O
    ON OL.OrderID = O.OrderID

INNER JOIN Retailers R
    ON O.RetailerID = R.RetailerID

INNER JOIN Cities C
    ON R.CityID = C.CityID

INNER JOIN Regions RG
    ON C.RegionID = RG.RegionID

INNER JOIN Distributors D
    ON R.DistributorID = D.DistributorID

INNER JOIN Products P
    ON OL.ProductID = P.ProductID

INNER JOIN ProductCategories PC
    ON P.CategoryID = PC.CategoryID

INNER JOIN Suppliers S
    ON P.SupplierID = S.SupplierID;
    --View result check
    SELECT TOP 10 *
FROM dbo.vw_OrderLineDetail;
--B2 — vw_DistributorPerformance
CREATE VIEW dbo.vw_DistributorPerformance
AS
SELECT
    D.DistributorID,
    D.DistributorName,
    RG.RegionName,
    SUM(OL.LineAmount) AS TotalRevenue,
    COUNT(DISTINCT O.OrderID) AS TotalOrders,
    COUNT(DISTINCT R.RetailerID) AS TotalRetailers

FROM Distributors D

INNER JOIN Cities C
    ON D.CityID = C.CityID

INNER JOIN Regions RG
    ON C.RegionID = RG.RegionID

LEFT JOIN Retailers R
    ON D.DistributorID = R.DistributorID

LEFT JOIN Orders O
    ON R.RetailerID = O.RetailerID

LEFT JOIN OrderLines OL
    ON O.OrderID = OL.OrderID

GROUP BY
    D.DistributorID,
    D.DistributorName,
    RG.RegionName;
    --B2 result Check
    SELECT *
FROM dbo.vw_DistributorPerformance
ORDER BY TotalRevenue DESC;
--B3 — vw_WarehouseFulfillment
--Warehouses table ke columns check
SELECT TABLE_NAME, COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Warehouses'
ORDER BY ORDINAL_POSITION;
--B3 — Create View
CREATE VIEW dbo.vw_WarehouseFulfillment
AS
SELECT
    O.OrderID,
    W.WarehouseName,
    WR.RegionName AS WarehouseRegion,
    RR.RegionName AS RetailerRegion

FROM Orders O

INNER JOIN Warehouses W
    ON O.WarehouseID = W.WarehouseID

INNER JOIN Cities WC
    ON W.CityID = WC.CityID

INNER JOIN Regions WR
    ON WC.RegionID = WR.RegionID

INNER JOIN Retailers R
    ON O.RetailerID = R.RetailerID

INNER JOIN Cities RC
    ON R.CityID = RC.CityID

INNER JOIN Regions RR
    ON RC.RegionID = RR.RegionID;
    --Result check
    SELECT *
FROM dbo.vw_WarehouseFulfillment;