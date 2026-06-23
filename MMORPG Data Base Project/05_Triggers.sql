/* =======================================================
   Author      : Taicy Mandundu
   Date        : 2025-08-20
   File        : Triggers.sql
   Purpose     : Create triggers to enforce business logic and log errors

======================================================= */
USE MMORPG_DB;
GO

IF OBJECT_ID('dbo.trg_timepurchase_afterinsert','TR') IS NOT NULL DROP TRIGGER dbo.trg_timepurchase_afterinsert;
GO

CREATE TRIGGER dbo.trg_timepurchase_afterinsert
ON dbo.timepurchase
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Update the accounts.expiresat by adding purchased days onto the greater of current expiresat or purchasedat
    UPDATE a
    SET a.expiresat = DATEADD(DAY, i.days,
                    CASE WHEN a.expiresat > i.purchasedat THEN a.expiresat ELSE i.purchasedat END)
    FROM dbo.accounts a
    JOIN inserted i ON i.accountid = a.accountid;
END;
GO

IF OBJECT_ID('dbo.trg_inventory_afterchange','TR') IS NOT NULL DROP TRIGGER dbo.trg_inventory_afterchange;
GO

CREATE TRIGGER dbo.trg_inventory_afterchange
ON dbo.inventory
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Ensure no character exceeds 8 slots; if violated log error and rollback
    IF EXISTS (
        SELECT 1
        FROM dbo.inventory inv
        JOIN inserted ins ON ins.characterid = inv.characterid
        GROUP BY inv.characterid
        HAVING COUNT(*) > 8
    )
    BEGIN
        DECLARE @errid INT = (SELECT TOP 1 errortypeid FROM dbo.errortypes WHERE typename = N'InventoryError');
        INSERT INTO dbo.errorlog (errortypeid, message, contextjson)
        VALUES (@errid, N'Inventory slot overflow (>8) detected after DML.', N'{}');

        RAISERROR('Inventory cannot exceed 8 slots.',16,1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END;
GO
