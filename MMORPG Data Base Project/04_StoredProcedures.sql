/* =======================================================
   Author      : Taicy Mandundu
   Date        : 2025-08-20
   File        : StoredProcedures.sql
   Purpose     : Stored procedures required by specification

======================================================= */
USE MMORPG_DB;
GO

/* spRegister
   Registers a new account given accountname and email.
   Validates uniqueness of accountname before insert. */
IF OBJECT_ID('dbo.spRegister','P') IS NOT NULL DROP PROCEDURE dbo.spRegister;
GO
CREATE PROCEDURE dbo.spRegister
    @accountname NVARCHAR(50),
    @email       NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    -- Validate required arguments
    IF @accountname IS NULL OR LTRIM(RTRIM(@accountname)) = ''
    BEGIN
        RAISERROR('Account name is required.',16,1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.accounts WHERE accountname = @accountname)
    BEGIN
        INSERT INTO dbo.errorlog (errortypeid, message, contextjson)
        SELECT err.errortypeid, N'Account registration failed: duplicate name', CONCAT(N'{{"accountname":"', @accountname, N'"}}')
        FROM dbo.errortypes err WHERE err.typename = N'DuplicateName';

        RAISERROR('Account name already exists.',16,1);
        RETURN;
    END

    INSERT INTO dbo.accounts (accountname, email)
    VALUES (@accountname, @email);

    SELECT SCOPE_IDENTITY() AS newaccountid;
END;
GO

/* spAddTime
   Adds days to an account's subscription. */
IF OBJECT_ID('dbo.spAddTime','P') IS NOT NULL DROP PROCEDURE dbo.spAddTime;
GO
CREATE PROCEDURE dbo.spAddTime
    @accountname NVARCHAR(50),
    @days        INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @accountid INT = NULL;

    SELECT @accountid = accountid
    FROM dbo.accounts
    WHERE accountname = @accountname;

    IF @accountid IS NULL
    BEGIN
        RAISERROR('Account not found.',16,1);
        RETURN;
    END

    IF @days <= 0
    BEGIN
        RAISERROR('Days must be positive.',16,1);
        RETURN;
    END

    INSERT INTO dbo.timepurchase (accountid, days)
    VALUES (@accountid, @days);

    -- trigger will update expiresat accordingly
END;
GO

/* spAddChar
   Adds a character to an existing account. */
IF OBJECT_ID('dbo.spAddChar','P') IS NOT NULL DROP PROCEDURE dbo.spAddChar;
GO
CREATE PROCEDURE dbo.spAddChar
    @accountname   NVARCHAR(50),
    @charactername NVARCHAR(60),
    @teamname      NVARCHAR(80),
    @skilllevel    INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @accountid INT = NULL;
    DECLARE @teamid INT = NULL;

    SELECT @accountid = accountid FROM dbo.accounts WHERE accountname = @accountname;
    IF @accountid IS NULL
    BEGIN
        RAISERROR('Account not found.',16,1);
        RETURN;
    END

    SELECT @teamid = teamid FROM dbo.teams WHERE teamname = @teamname;
    IF @teamid IS NULL
    BEGIN
        RAISERROR('Team not found.',16,1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.characters WHERE charactername = @charactername)
    BEGIN
        INSERT INTO dbo.errorlog (errortypeid, message, contextjson)
        SELECT err.errortypeid, N'Character creation failed: duplicate name', CONCAT(N'{{"charactername":"', @charactername, N'"}}')
        FROM dbo.errortypes err WHERE err.typename = N'DuplicateName';

        RAISERROR('Character name already exists.',16,1);
        RETURN;
    END

    IF @skilllevel NOT BETWEEN 1 AND 100
    BEGIN
        RAISERROR('Skill level must be between 1 and 100.',16,1);
        RETURN;
    END

    INSERT INTO dbo.characters (accountid, teamid, charactername, skilllevel)
    VALUES (@accountid, @teamid, @charactername, @skilllevel);

    SELECT SCOPE_IDENTITY() AS newcharacterid;
END;
GO

/* spAddItem
   Adds an item to a character's inventory; stacks if item exists; ensures slot capacity. */
IF OBJECT_ID('dbo.spAddItem','P') IS NOT NULL DROP PROCEDURE dbo.spAddItem;
GO
CREATE PROCEDURE dbo.spAddItem
    @charactername NVARCHAR(60),
    @itemname      NVARCHAR(100),
    @addquantity   INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @addquantity <= 0
    BEGIN
        RAISERROR('Quantity must be positive.',16,1);
        RETURN;
    END

    DECLARE @characterid INT = NULL;
    DECLARE @itemid INT = NULL;
    DECLARE @slotno TINYINT = NULL;

    SELECT @characterid = characterid FROM dbo.characters WHERE charactername = @charactername;
    IF @characterid IS NULL
    BEGIN
        RAISERROR('Character not found.',16,1);
        RETURN;
    END

    SELECT @itemid = itemid FROM dbo.items WHERE itemname = @itemname;
    IF @itemid IS NULL
    BEGIN
        RAISERROR('Item not found.',16,1);
        RETURN;
    END

    -- If character already has the item, stack in same slot
    IF EXISTS (SELECT 1 FROM dbo.inventory WHERE characterid = @characterid AND itemid = @itemid)
    BEGIN
        UPDATE dbo.inventory
        SET quantity = quantity + @addquantity
        WHERE characterid = @characterid AND itemid = @itemid;

    SELECT @characterid AS characterid, @itemid AS itemid, (SELECT slotno FROM dbo.inventory WHERE characterid = @characterid AND itemid = @itemid) AS slotno,
               (SELECT quantity FROM dbo.inventory WHERE characterid = @characterid AND itemid = @itemid) AS newquantity;
        RETURN;
    END

    -- Need a free slot (1..8). Use set-based approach to find first free slot.
    ;WITH slots AS (
        SELECT v.s AS slotno
        FROM (VALUES(1),(2),(3),(4),(5),(6),(7),(8)) v(s)
        EXCEPT
        SELECT slotno FROM dbo.inventory WHERE characterid = @characterid
    )
    SELECT TOP 1 @slotno = slotno FROM slots ORDER BY slotno;

    IF @slotno IS NULL
    BEGIN
        INSERT INTO dbo.errorlog (errortypeid, message, contextjson)
        SELECT err.errortypeid, N'Add item failed: no free inventory slot', CONCAT(N'{{"characterid":', CAST(@characterid AS NVARCHAR(10)), N',"itemid":', CAST(@itemid AS NVARCHAR(10)), N'}}')
        FROM dbo.errortypes err WHERE err.typename = N'ItemAddFailed';

        RAISERROR('No free inventory slot.',16,1);
        RETURN;
    END

    INSERT INTO dbo.inventory (characterid, slotno, itemid, quantity)
    VALUES (@characterid, @slotno, @itemid, @addquantity);

    SELECT @characterid AS characterid, @itemid AS itemid, @slotno AS slotno, @addquantity AS addedquantity;
END;
GO

/* spSendLetter
   Produces a text letter for each account indicating days left and optional news.
   Demonstrates use of a WHILE loop for iteration (mark-sheet requirement). */
IF OBJECT_ID('dbo.spSendLetter','P') IS NOT NULL DROP PROCEDURE dbo.spSendLetter;
GO
CREATE PROCEDURE dbo.spSendLetter
    @includenews BIT = 0,
    @news NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- create a temp table to iterate using WHILE
    CREATE TABLE #letters
    (
        rownum INT IDENTITY(1,1) PRIMARY KEY,
        accountid INT,
        accountname NVARCHAR(50),
        daysremaining INT
    );

    INSERT INTO #letters (accountid, accountname, daysremaining)
    SELECT
        a.accountid,
        a.accountname,
        DATEDIFF(DAY, SYSUTCDATETIME(), a.expiresat) AS daysremaining
    FROM dbo.accounts a
    ORDER BY a.accountname;

    DECLARE @maxrow INT = (SELECT COUNT(1) FROM #letters);
    DECLARE @current INT = 1;

    WHILE @current <= @maxrow
    BEGIN
        DECLARE @acctname NVARCHAR(50);
        DECLARE @days INT;

        SELECT @acctname = accountname, @days = daysremaining
        FROM #letters WHERE rownum = @current;

        IF @includenews = 1 AND @news IS NOT NULL
        BEGIN
            PRINT CONCAT('Hello ', @acctname, ', you have ', CAST(@days AS NVARCHAR(10)), ' day(s) remaining. Latest news: ', @news);
        END
        ELSE
        BEGIN
            PRINT CONCAT('Hello ', @acctname, ', you have ', CAST(@days AS NVARCHAR(10)), ' day(s) remaining.');
        END

        SET @current = @current + 1;
    END

    DROP TABLE #letters;
END;
GO
