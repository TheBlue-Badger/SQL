/* =======================================================
   Author      : Taicy Mandundu
   Date        : 2025-08-20
   File        : Insert SampleData.sql
   Purpose     : Insert sample data demonstrating constraints and behavior

======================================================= */
USE MMORPG_DB;
GO

-- Insert error types (used by triggers and procedures)
INSERT INTO dbo.errortypes (typename)
VALUES (N'InventoryError'), (N'DuplicateName'), (N'ItemAddFailed'), (N'General');
GO

-- Insert teams
INSERT INTO dbo.teams (teamname)
VALUES (N'Crimson Blades'), (N'Moonlit Order'), (N'Verdant Pact'), (N'Obsidian Guard');
GO

-- Insert items
INSERT INTO dbo.items (itemname, itemtype, rarity)
VALUES
  (N'Health Potion', N'Consumable', N'Common'),
  (N'Mana Potion',   N'Consumable', N'Common'),
  (N'Iron Sword',    N'Weapon',     N'Uncommon'),
  (N'Knight Shield', N'Armor',      N'Uncommon'),
  (N'Arcane Staff',  N'Weapon',     N'Rare'),
  (N'Phoenix Feather', N'Crafting',  N'Epic'),
  (N'Dragon Scale',    N'Crafting',  N'Legendary');
GO

-- Insert accounts
INSERT INTO dbo.accounts (accountname, email)
VALUES
  (N'AlphaWolf',  N'alpha@example.com'),
  (N'BladeDancer',N'blade@example.com'),
  (N'ShadowFox',  N'shadow@example.com'),
  (N'RiftRunner', N'rift@example.com');
GO

-- Time purchases to activate accounts (trigger will update expiresat)
INSERT INTO dbo.timepurchase (accountid, days)
VALUES
  (1, 30), (1, 15),
  (2, 60),
  (3, 1);
GO

-- Insert characters (accountid and teamid correspond to previously inserted rows)
INSERT INTO dbo.characters (accountid, teamid, charactername, skilllevel)
VALUES
  (1, 1, N'Fenrir', 85),
  (1, 2, N'Luna',   92),
  (2, 2, N'Aster',  76),
  (2, 4, N'Kade',   66),
  (3, 3, N'Nyx',    99),
  (4, 1, N'Orion',  55);
GO

-- Inventory examples (characterid refer to above characters)
INSERT INTO dbo.inventory (characterid, slotno, itemid, quantity)
VALUES
  (1,1,1,10),
  (1,2,3,1),
  (1,3,4,1),
  (2,1,1,5),
  (2,2,5,1),
  (5,1,2,25),
  (5,2,1,30),
  (5,3,6,2),
  (5,4,7,1),
  (3,1,1,2);
GO
