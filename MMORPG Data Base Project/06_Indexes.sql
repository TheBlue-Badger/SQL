/* =======================================================
   Author      : Taicy Mandundu
   Date        : 2025-08-20
   File        : Indexes.sql
   Purpose     : Create helpful nonclustered indexes

======================================================= */
USE MMORPG_DB;
GO

-- Accounts by expiresat for quick blocked lookup
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'ix_accounts_expiresat' AND object_id = OBJECT_ID('dbo.accounts')) 
    DROP INDEX ix_accounts_expiresat ON dbo.accounts;
CREATE NONCLUSTERED INDEX ix_accounts_expiresat
ON dbo.accounts (expiresat)
INCLUDE (accountname, email);
GO

-- Characters by account for fast joins
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'ix_characters_account' AND object_id = OBJECT_ID('dbo.characters')) 
    DROP INDEX ix_characters_account ON dbo.characters;
CREATE NONCLUSTERED INDEX ix_characters_account
ON dbo.characters (accountid)
INCLUDE (charactername, skilllevel);
GO

-- Inventory composite index for character + item lookups
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'ix_inventory_char_item' AND object_id = OBJECT_ID('dbo.inventory')) 
    DROP INDEX ix_inventory_char_item ON dbo.inventory;
CREATE NONCLUSTERED INDEX ix_inventory_char_item
ON dbo.inventory (characterid, itemid)
INCLUDE (slotno, quantity);
GO

-- TimePurchase index for account history
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'ix_timepurchase_account' AND object_id = OBJECT_ID('dbo.timepurchase')) 
    DROP INDEX ix_timepurchase_account ON dbo.timepurchase;
CREATE NONCLUSTERED INDEX ix_timepurchase_account
ON dbo.timepurchase (accountid)
INCLUDE (days, purchasedat);
GO
