/* =======================================================
   Author      : Taicy Mandundu
   Date        : 2025-08-20
   File        : Create Database and Tables.sql
   Purpose     : Create database and all tables with constraints

======================================================= */
-- Create database if not exists and set context
IF DB_ID('MMORPG_DB') IS NULL
BEGIN
    CREATE DATABASE MMORPG_DB;
END;
GO

USE MMORPG_DB;
GO

-- Drop dependent objects 
IF OBJECT_ID('dbo.inventory', 'U') IS NOT NULL
    DROP TABLE dbo.inventory;
IF OBJECT_ID('dbo.characters', 'U') IS NOT NULL
    DROP TABLE dbo.characters;
IF OBJECT_ID('dbo.items', 'U') IS NOT NULL
    DROP TABLE dbo.items;
IF OBJECT_ID('dbo.teams', 'U') IS NOT NULL
    DROP TABLE dbo.teams;
IF OBJECT_ID('dbo.timepurchase', 'U') IS NOT NULL
    DROP TABLE dbo.timepurchase;
IF OBJECT_ID('dbo.errorlog', 'U') IS NOT NULL
    DROP TABLE dbo.errorlog;
IF OBJECT_ID('dbo.errortypes', 'U') IS NOT NULL
    DROP TABLE dbo.errortypes;
IF OBJECT_ID('dbo.accounts', 'U') IS NOT NULL
    DROP TABLE dbo.accounts;
GO

-- accounts table
CREATE TABLE dbo.accounts
(
    accountid       INT IDENTITY(1,1) PRIMARY KEY,
    accountname     NVARCHAR(50) NOT NULL CONSTRAINT uq_accounts_accountname UNIQUE,
    email           NVARCHAR(255) NOT NULL,
    createdat       DATETIME2(0) NOT NULL CONSTRAINT df_accounts_createdat DEFAULT SYSUTCDATETIME(),
    expiresat       DATETIME2(0) NOT NULL CONSTRAINT df_accounts_expiresat DEFAULT SYSUTCDATETIME(),
    -- status is computed for readability; persisted to allow indexing if desired
    status          AS (CASE WHEN expiresat > SYSUTCDATETIME() THEN 'ACTIVE' ELSE 'BLOCKED' END) PERSISTED
);
GO

-- time purchases table: tracks when players buy more days
CREATE TABLE dbo.timepurchase
(
    timepurchaseid  INT IDENTITY(1,1) PRIMARY KEY,
    accountid       INT NOT NULL,
    days            INT NOT NULL CONSTRAINT chk_timepurchase_days CHECK (days > 0 AND days <= 3650),
    purchasedat     DATETIME2(0) NOT NULL CONSTRAINT df_timepurchase_purchasedat DEFAULT SYSUTCDATETIME(),
    CONSTRAINT fk_timepurchase_account FOREIGN KEY (accountid) REFERENCES dbo.accounts(accountid) ON DELETE CASCADE
);
GO

-- teams lookup table
CREATE TABLE dbo.teams
(
    teamid    INT IDENTITY(1,1) PRIMARY KEY,
    teamname  NVARCHAR(80) NOT NULL CONSTRAINT uq_teams_teamname UNIQUE
);
GO

-- characters table: one account can have many characters
CREATE TABLE dbo.characters
(
    characterid     INT IDENTITY(1,1) PRIMARY KEY,
    accountid       INT NOT NULL,
    teamid          INT NOT NULL,
    charactername   NVARCHAR(60) NOT NULL CONSTRAINT uq_characters_charactername UNIQUE,
    skilllevel      INT NOT NULL CONSTRAINT chk_characters_skilllevel CHECK (skilllevel BETWEEN 1 AND 100),
    createdat       DATETIME2(0) NOT NULL CONSTRAINT df_characters_createdate DEFAULT SYSUTCDATETIME(),
    CONSTRAINT fk_characters_account FOREIGN KEY (accountid) REFERENCES dbo.accounts(accountid) ON DELETE CASCADE,
    CONSTRAINT fk_characters_team FOREIGN KEY (teamid) REFERENCES dbo.teams(teamid)
);
GO

-- items lookup table
CREATE TABLE dbo.items
(
    itemid     INT IDENTITY(1,1) PRIMARY KEY,
    itemname   NVARCHAR(100) NOT NULL CONSTRAINT uq_items_itemname UNIQUE,
    itemtype   NVARCHAR(50) NOT NULL,
    rarity     NVARCHAR(20) NOT NULL CONSTRAINT chk_items_rarity CHECK (rarity IN ('Common','Uncommon','Rare','Epic','Legendary'))
);
GO

-- inventory table: character may have up to 8 slots; items stack (one item per character per slot)
CREATE TABLE dbo.inventory
(
    characterid INT NOT NULL,
    slotno      TINYINT NOT NULL CONSTRAINT chk_inventory_slotno CHECK (slotno BETWEEN 1 AND 8),
    itemid      INT NOT NULL,
    quantity    INT NOT NULL CONSTRAINT chk_inventory_quantity CHECK (quantity > 0 AND quantity <= 99999),
    CONSTRAINT pk_inventory PRIMARY KEY (characterid, slotno),
    CONSTRAINT fk_inventory_character FOREIGN KEY (characterid) REFERENCES dbo.characters(characterid) ON DELETE CASCADE,
    CONSTRAINT fk_inventory_item FOREIGN KEY (itemid) REFERENCES dbo.items(itemid),
    CONSTRAINT uq_inventory_character_item UNIQUE (characterid, itemid)
);
GO

-- error types lookup
CREATE TABLE dbo.errortypes
(
    errortypeid INT IDENTITY(1,1) PRIMARY KEY,
    typename    NVARCHAR(60) NOT NULL CONSTRAINT uq_errortypes_typename UNIQUE
);
GO

-- error log table
CREATE TABLE dbo.errorlog
(
    errorid     BIGINT IDENTITY(1,1) PRIMARY KEY,
    errortypeid INT NOT NULL,
    message     NVARCHAR(4000) NOT NULL,
    occurredat  DATETIME2(0) NOT NULL CONSTRAINT df_errorlog_occurredat DEFAULT SYSUTCDATETIME(),
    contextjson NVARCHAR(MAX) NULL,
    CONSTRAINT fk_errorlog_type FOREIGN KEY (errortypeid) REFERENCES dbo.errortypes(errortypeid)
);
GO
