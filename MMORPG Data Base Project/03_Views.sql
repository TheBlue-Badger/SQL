/* =======================================================
   Author      : Taicy Mandundu
   Date        : 2025-08-20
   File        : Views.sql
   Purpose     : Create the required views for reporting

======================================================= */
USE MMORPG_DB;
GO

IF OBJECT_ID('dbo.vwBlockedAccounts','V') IS NOT NULL DROP VIEW dbo.vwBlockedAccounts;
IF OBJECT_ID('dbo.vwTopSkill','V') IS NOT NULL DROP VIEW dbo.vwTopSkill;
IF OBJECT_ID('dbo.vwTopStackedItems','V') IS NOT NULL DROP VIEW dbo.vwTopStackedItems;
IF OBJECT_ID('dbo.vwPopItems','V') IS NOT NULL DROP VIEW dbo.vwPopItems;
GO

CREATE VIEW dbo.vwBlockedAccounts AS
SELECT
    a.accountid,
    a.accountname,
    a.email,
    a.expiresat,
    a.status
FROM
    dbo.accounts a
WHERE
    a.expiresat <= SYSUTCDATETIME();
GO

CREATE VIEW dbo.vwTopSkill AS
SELECT TOP 20
    c.characterid,
    c.charactername,
    c.skilllevel,
    a.accountid,
    a.accountname,
    a.email,
    a.status,
    t.teamname
FROM
    dbo.characters c
    JOIN dbo.accounts a ON a.accountid = c.accountid
    JOIN dbo.teams t ON t.teamid = c.teamid
ORDER BY
    c.skilllevel DESC,
    c.charactername ASC;
GO

CREATE VIEW dbo.vwTopStackedItems AS
WITH totals AS
(
    SELECT
        inv.itemid,
        SUM(inv.quantity) AS totalqty
    FROM
        dbo.inventory inv
    GROUP BY
        inv.itemid
)
SELECT TOP 20
    i.itemid,
    i.itemname,
    i.itemtype,
    i.rarity,
    tot.totalqty,
    inv.characterid,
    c.charactername,
    inv.slotno,
    inv.quantity
FROM
    totals tot
    JOIN dbo.items i ON i.itemid = tot.itemid
    JOIN dbo.inventory inv ON inv.itemid = i.itemid
    JOIN dbo.characters c ON c.characterid = inv.characterid
ORDER BY
    tot.totalqty DESC,
    i.itemname,
    c.charactername;
GO

CREATE VIEW dbo.vwPopItems AS
SELECT TOP 5
    i.itemid,
    i.itemname,
    COUNT(DISTINCT inv.characterid) AS charcount
FROM
    dbo.items i
    JOIN dbo.inventory inv ON inv.itemid = i.itemid
GROUP BY
    i.itemid,
    i.itemname
ORDER BY
    COUNT(DISTINCT inv.characterid) DESC,
    i.itemname ASC;
GO
