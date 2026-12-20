
-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 37: Database Schema and Relationship Documentation
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;

-- ============================================================
-- SECTION 1: Database table inventory
-- ============================================================

SELECT
    s.name AS SchemaName,
    t.name AS TableName,
    COUNT(c.column_id) AS TotalColumns
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
INNER JOIN sys.columns AS c
    ON t.object_id = c.object_id
WHERE s.name = 'dbo'
GROUP BY
    s.name,
    t.name
ORDER BY
    t.name;

-- ============================================================
-- SECTION 2: Column definitions and primary keys
-- ============================================================

SELECT
    t.name AS TableName,
    c.column_id AS ColumnPosition,
    c.name AS ColumnName,
    ty.name AS DataType,
    c.max_length AS MaxLengthBytes,
    c.precision AS NumericPrecision,
    c.scale AS NumericScale,
    c.is_nullable AS IsNullable,

    CASE
        WHEN EXISTS (
            SELECT 1
            FROM sys.indexes AS i
            INNER JOIN sys.index_columns AS ic
                ON i.object_id = ic.object_id
                AND i.index_id = ic.index_id
            WHERE i.object_id = t.object_id
                AND i.is_primary_key = 1
                AND ic.column_id = c.column_id
                AND ic.key_ordinal > 0
        )
        THEN 1
        ELSE 0
    END AS IsPrimaryKey

FROM sys.tables AS t
INNER JOIN sys.columns AS c
    ON t.object_id = c.object_id
INNER JOIN sys.types AS ty
    ON c.user_type_id = ty.user_type_id
WHERE SCHEMA_NAME(t.schema_id) = 'dbo'
ORDER BY
    t.name,
    c.column_id;

-- ============================================================
-- SECTION 3: Foreign key relationships
-- ============================================================

SELECT
    fk.name AS ForeignKeyName,
    OBJECT_NAME(fkc.parent_object_id) AS ChildTable,
    pc.name AS ChildColumn,
    OBJECT_NAME(fkc.referenced_object_id) AS ParentTable,
    rc.name AS ParentColumn,
    fkc.constraint_column_id AS KeyColumnPosition,
    fk.delete_referential_action_desc AS DeleteAction,
    fk.update_referential_action_desc AS UpdateAction,
    fk.is_disabled AS IsDisabled,
    fk.is_not_trusted AS IsNotTrusted

FROM sys.foreign_keys AS fk
INNER JOIN sys.foreign_key_columns AS fkc
    ON fk.object_id = fkc.constraint_object_id
INNER JOIN sys.columns AS pc
    ON fkc.parent_object_id = pc.object_id
    AND fkc.parent_column_id = pc.column_id
INNER JOIN sys.columns AS rc
    ON fkc.referenced_object_id = rc.object_id
    AND fkc.referenced_column_id = rc.column_id
WHERE OBJECT_SCHEMA_NAME(fkc.parent_object_id) = 'dbo'
ORDER BY
    ChildTable,
    ForeignKeyName,
    KeyColumnPosition;

-- ============================================================
-- SECTION 4: Database object summary
-- ============================================================

SELECT
    'User Tables' AS ObjectType,
    COUNT(*) AS TotalObjects
FROM sys.tables
WHERE SCHEMA_NAME(schema_id) = 'dbo'

UNION ALL

SELECT
    'Views',
    COUNT(*)
FROM sys.views
WHERE SCHEMA_NAME(schema_id) = 'dbo'

UNION ALL

SELECT
    'Stored Procedures',
    COUNT(*)
FROM sys.procedures
WHERE SCHEMA_NAME(schema_id) = 'dbo'

UNION ALL

SELECT
    'Foreign Key Constraints',
    COUNT(*)
FROM sys.foreign_keys
WHERE OBJECT_SCHEMA_NAME(parent_object_id) = 'dbo';
