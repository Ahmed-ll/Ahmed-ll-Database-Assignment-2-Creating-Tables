CREATE DATABASE BidNile;

USE BidNile;

GO
CREATE SCHEMA Users;
GO
CREATE SCHEMA Inventory;
GO
CREATE SCHEMA Trading;
GO
CREATE SCHEMA Financial;
GO

CREATE TABLE Users.Members
(
    Id      UNIQUEIDENTIFIER NOT NULL
        CONSTRAINT DF_Member_MemberId DEFAULT NEWID(),

    FullName      NVARCHAR(100)    NOT NULL,
    Email         VARCHAR(254)     NOT NULL,
    Mobile        VARCHAR(16)      NOT NULL,
    NationalId    VARCHAR(20)      NOT NULL,
    BirthDate     DATE             NOT NULL,
    CityId        INT              NOT NULL,
    InvitedById   UNIQUEIDENTIFIER NULL,

    RegisteredAt  DATETIME2(3)     NOT NULL
        CONSTRAINT DF_Member_RegisteredAt DEFAULT SYSDATETIME(),
    
    IsVerified    BIT              NOT NULL
        CONSTRAINT DF_Member_IsVerified DEFAULT 0,

    CONSTRAINT PK_Member             PRIMARY KEY (Id),
    CONSTRAINT UQ_Member_Email       UNIQUE (Email),
    CONSTRAINT UQ_Member_NationalId  UNIQUE (NationalId),
    CONSTRAINT CK_Member_Mobile      CHECK (Mobile LIKE '+%' AND SUBSTRING(Mobile, 2, 15) NOT LIKE '%[^0-9]%'
                          AND LEN(Mobile) BETWEEN 2 AND 16),
    CONSTRAINT CK_Member_BirthDate   CHECK (BirthDate <= DATEADD(YEAR, -18, CAST(SYSDATETIME() AS DATE))),
    CONSTRAINT CK_Member_NationalId CHECK (NationalId NOT LIKE '%[^A-Za-z0-9]%'),
    CONSTRAINT CK_Member_InvitedById CHECK (InvitedById <> Id)
);




CREATE TABLE Users.Cities
(
  Id INT IDENTITY NOT NULL, 
  Name NVARCHAR(60) NOT NULL,
  CountryCode CHAR(2) NOT NULL,

  CONSTRAINT PK_City PRIMARY KEY (Id),
  CONSTRAINT UQ_City_Name_CountryCode UNIQUE (Name,CountryCode),
  CONSTRAINT CK_City_CountryCode CHECK (CountryCode IN ('EG', 'SA', 'AE'))
);



CREATE TABLE Financial.Wallets
(
  Id INT IDENTITY NOT NULL, 
  MemberId    UNIQUEIDENTIFIER NOT NULL,
  Balance     DECIMAL(12,2) NOT NULL
        CONSTRAINT DF_Wallet_Balance DEFAULT 0,
  HeldAmount  DECIMAL(12,2) NOT NULL
        CONSTRAINT DF_Wallet_HeldAmount DEFAULT 0,
  Currency    CHAR(3) NOT NULL
        CONSTRAINT DF_Wallet_Currency DEFAULT 'EGP',
  UpdatedAt   DATETIME2(3) NOT NULL
          CONSTRAINT DF_Wallet_LastUpdated DEFAULT SYSDATETIME(),

  CONSTRAINT PK_Wallet PRIMARY KEY (Id),
  CONSTRAINT UQ_Wallet_MemberId UNIQUE (MemberId),
  CONSTRAINT CK_Wallet_Balance CHECK (Balance >= 0),
  CONSTRAINT CK_Wallet_HeldAmount CHECK (HeldAmount BETWEEN 0 AND Balance)
);



CREATE TABLE Users.Employees
(
  Id INT IDENTITY NOT NULL,  
  MemberId     UNIQUEIDENTIFIER NOT NULL,     
  WarehouseId  INT NOT NULL,
   
  CONSTRAINT PK_Employee PRIMARY KEY (Id),
  CONSTRAINT UQ_Employee_MemberId UNIQUE (MemberId)
);


CREATE TABLE Inventory.Warehouses
(
  Id            INT IDENTITY NOT NULL,       
  Name          NVARCHAR(80) NOT NULL,
  Capacity      INT NOT NULL,
  Latitude      FLOAT NOT NULL,
  Longitude     FLOAT NOT NULL,
  CityId        INT NOT NULL,                   
  ManagerId     UNIQUEIDENTIFIER NOT NULL,      
  ManagerSince  DATE  NOT NULL,

  CONSTRAINT PK_Warehouse PRIMARY KEY (Id),
  CONSTRAINT UQ_Warehouse_Name UNIQUE (Name),
  CONSTRAINT CK_Warehouse_Capacity CHECK (Capacity > 0),
  CONSTRAINT CK_Warehouse_Latitude CHECK (Latitude BETWEEN -90 AND 90),
  CONSTRAINT CK_Warehouse_Longitude CHECK (Longitude BETWEEN -180 AND 180),
  CONSTRAINT UQ_Warehouse_ManagerId UNIQUE (ManagerId)
);

CREATE TABLE Inventory.Categories
(
  Id INT IDENTITY NOT NULL,  
  CategoryCode        INT NOT NULL,                 
  EnglishName         VARCHAR(50) NOT NULL,
  ArabicName          NVARCHAR(50) NULL,
  CommissionPct       DECIMAL(4,2) NOT NULL,
  ParentCategoryCode  INT NULL,  
  
  CONSTRAINT PK_Category PRIMARY KEY (Id),
  CONSTRAINT UQ_Category_CategoryCode UNIQUE (CategoryCode),
  CONSTRAINT UQ_Category_EnglishName UNIQUE (EnglishName),
  CONSTRAINT CK_Category_CommissionPct CHECK (CommissionPct BETWEEN 0 AND 30),
  CONSTRAINT CK_Category_Parent CHECK (ParentCategoryCode <> CategoryCode)
);


CREATE TABLE Inventory.Items
(
  Id              INT IDENTITY,           
  Title           NVARCHAR(150) NOT NULL,
  Description     NVARCHAR(MAX) NULL,
  ConditionScore  TINYINT NOT NULL,
  Specs           NVARCHAR(MAX) NOT NULL,          
  CategoryCode    INT NOT NULL,                    
  WarehouseId     INT,                    
  InspectorId     UNIQUEIDENTIFIER,      
  SellerId        UNIQUEIDENTIFIER NOT NULL,  
  ListedAt        DATETIME2(3) NOT NULL
        CONSTRAINT DF_Items_ListedAt DEFAULT SYSDATETIME(),
  
  CONSTRAINT PK_Item PRIMARY KEY (Id),
  CONSTRAINT CK_Item_ConditionScore CHECK (ConditionScore BETWEEN 1 AND 10),
  CONSTRAINT CK_Item_Inspector_Seller CHECK (InspectorId <> SellerId),
  CONSTRAINT CK_Item_Specs CHECK (ISJSON(Specs) = 1)

);

CREATE TABLE Inventory.ItemPhotos
(
  Id        INT IDENTITY,
  ItemId    INT  NOT NULL,                         
  Position  TINYINT NOT NULL,                
  Url       VARCHAR(500) NOT NULL,
  IsMain    BIT NOT NULL
        CONSTRAINT DF_ItemPhoto_IsMain DEFAULT 0,

  CONSTRAINT PK_ItemPhoto PRIMARY KEY (Id),
  CONSTRAINT UQ_ItemPhoto_Item_Position UNIQUE (ItemId,Position),
  CONSTRAINT CK_ItemPhoto_Position CHECK (Position BETWEEN 1 AND 20)
);

CREATE TABLE Trading.Auctions
(
  Id      INT IDENTITY,            
  ItemId         INT NOT NULL,                     
  StartingPrice  DECIMAL(12,2) NOT NULL,
  ReservePrice   DECIMAL(12,2),
  BidIncrement   DECIMAL(12,2)  NOT NULL
            CONSTRAINT DF_Auction_BidIncrement DEFAULT 50.00,
  StartAt        DATETIMEOFFSET NOT NULL,
  EndAt          DATETIMEOFFSET NOT NULL,
  Status         VARCHAR(9) NOT NULL 
          CONSTRAINT DF_Auction_Status DEFAULT 'Draft',

  CONSTRAINT PK_Auction PRIMARY KEY (Id),
  CONSTRAINT CK_Auction_StartingPrice CHECK (StartingPrice > 0),
  CONSTRAINT CK_Auction_ReservePrice CHECK (ReservePrice >= StartingPrice),
  CONSTRAINT CK_Auction_EndAt CHECK (EndAt > StartAt),
  CONSTRAINT CK_Auction_BidIncrement CHECK (BidIncrement > 0),
  CONSTRAINT CK_Auction_Status CHECK (Status IN ('Draft' , 'Live','Ended','Cancelled'))
);

CREATE TABLE Trading.Bids
(
  Id       BIGINT IDENTITY,       
  AuctionId   INT NOT NULL,                 
  MemberId    UNIQUEIDENTIFIER NOT NULL,     
  Amount      DECIMAL(12,2) NOT NULL,
  PlacedAt    DATETIME2(3) NOT NULL
            CONSTRAINT DF_Bids_PlacedAt DEFAULT SYSDATETIME(),
  IpAddress   VARCHAR(45) NOT NULL,

  CONSTRAINT PK_Bid PRIMARY KEY (Id),
  CONSTRAINT CK_Bid_Amount CHECK (Amount > 0),
  CONSTRAINT UQ_Bid_Auction_Amount UNIQUE (AuctionId, Amount)
);

CREATE TABLE Trading.AuctionFollows
(
  Id INT IDENTITY,
  MemberId    UNIQUEIDENTIFIER NOT NULL ,      
  AuctionId   INT NOT NULL ,                
  FollowedAt  DATETIME2(3) NOT NULL ,	
  

  CONSTRAINT PK_AuctionFollow PRIMARY KEY (Id),
  CONSTRAINT UQ_AuctionFollow UNIQUE (MemberId, AuctionId)
);

-- =============================== 3.1 FOREIGN KEYS ===================================

ALTER TABLE Users.Members
  ADD CONSTRAINT FK_Member_InvitedBy FOREIGN KEY (InvitedById)
        REFERENCES Users.Members(Id),
      CONSTRAINT FK_Member_City FOREIGN KEY (CityId)
        REFERENCES Users.Cities(Id);


ALTER TABLE Users.Employees
  ADD CONSTRAINT FK_Employee_Member FOREIGN KEY (MemberId)
        REFERENCES Users.Members(Id),
      CONSTRAINT FK_Employee_Warehouse FOREIGN KEY (WarehouseId)
        REFERENCES Inventory.Warehouses(Id);

ALTER TABLE Financial.Wallets
  ADD CONSTRAINT FK_Wallet_Member FOREIGN KEY (MemberId)
        REFERENCES Users.Members(Id);


ALTER TABLE Inventory.Warehouses
  ADD CONSTRAINT FK_Warehouse_Manager FOREIGN KEY (ManagerId)
        REFERENCES Users.Employees(MemberId),
      CONSTRAINT FK_Warehouse_City FOREIGN KEY (CityId)
        REFERENCES Users.Cities(Id);

ALTER TABLE Inventory.Categories
  ADD CONSTRAINT FK_Category_Parent FOREIGN KEY (ParentCategoryCode)
        REFERENCES Inventory.Categories(CategoryCode);

ALTER TABLE Inventory.Items
  ADD CONSTRAINT FK_Item_Category FOREIGN KEY (CategoryCode)
        REFERENCES Inventory.Categories(CategoryCode),
      CONSTRAINT FK_Item_Warehouse FOREIGN KEY (WarehouseId)
        REFERENCES Inventory.Warehouses(Id),
      CONSTRAINT FK_Item_Inspector FOREIGN KEY (InspectorId)
        REFERENCES Users.Employees(MemberId),
      CONSTRAINT FK_Item_Seller FOREIGN KEY (SellerId)
        REFERENCES Users.Members(Id);

ALTER TABLE Inventory.ItemPhotos
  ADD CONSTRAINT FK_ItemPhoto_Item FOREIGN KEY (ItemId)
        REFERENCES Inventory.Items(Id) ON DELETE CASCADE;

ALTER TABLE Trading.Auctions
  ADD CONSTRAINT FK_Auction_Item FOREIGN KEY (ItemId)
        REFERENCES Inventory.Items(Id);

ALTER TABLE Trading.Bids
  ADD CONSTRAINT FK_Bid_Auction FOREIGN KEY (AuctionId)
        REFERENCES Trading.Auctions(Id),
      CONSTRAINT FK_Bid_Member FOREIGN KEY (MemberId)
        REFERENCES Users.Members(Id);

ALTER TABLE Trading.AuctionFollows
  ADD CONSTRAINT FK_AuctionFollow_Member FOREIGN KEY (MemberId)
        REFERENCES Users.Members(Id) ON DELETE CASCADE,
      CONSTRAINT FK_AuctionFollow_Auction FOREIGN KEY (AuctionId)
        REFERENCES Trading.Auctions(Id) ON DELETE CASCADE;


-- =============================== 3.2 ADD LANUAGE ===================================

ALTER TABLE Users.Members
    ADD AppLanguage CHAR(2) NOT NULL
    CONSTRAINT DF_Member_AppLanguage DEFAULT 'AR',
    CONSTRAINT CK_Member_AppLanguage CHECK (AppLanguage  IN ('AR','EN'));

-- =============================== 3.3 ADD Featured ===================================
ALTER TABLE Inventory.Items
    ADD Featured BIT NOT NULL
    CONSTRAINT DF_Item_Featured DEFAULT 0;

-- =============================== 3.4 RENAME ===================================
EXEC sp_rename 'Trading.Bids.IpAddress', 'DeviceIp';

ALTER TABLE Inventory.Warehouses
DROP CONSTRAINT CK_Warehouse_Capacity; -- to allow rename column

EXEC sp_rename 'Inventory.Warehouses.Capacity', 'MaxItems';

-- =============================== 3.5 CHANGE FULLNAME ===================================
ALTER TABLE Users.Members
  ALTER COLUMN FullName NVARCHAR(150) NOT NULL;

-- =============================== 3.6 CHANGE MAXITEMS ===================================

ALTER TABLE Inventory.Warehouses
ALTER COLUMN MaxItems SMALLINT NOT NULL; -- Rejected because of check constraint that related to it

ALTER TABLE Inventory.Warehouses
ALTER COLUMN MaxItems SMALLINT NOT NULL;


ALTER TABLE Inventory.Warehouses
ADD CONSTRAINT CK_Warehouse_MaxItems
CHECK (MaxItems > 0);


-- =============================== 3.7 CHANAGE MAX COMMISSION ===================================
ALTER TABLE Inventory.Categories
DROP CONSTRAINT CK_Category_CommissionPct; 

ALTER TABLE Inventory.Categories
ADD CONSTRAINT CK_Category_CommissionPct
CHECK (CommissionPct BETWEEN 0 AND 25);


-- =============================== 3.8 ADD REVIEWED FIRST ===================================
ALTER TABLE Trading.Auctions
DROP CONSTRAINT CK_Auction_Status;

ALTER TABLE Trading.Auctions
DROP CONSTRAINT DF_Auction_Status;

ALTER TABLE Trading.Auctions
ALTER COLUMN Status VARCHAR(15) NOT NULL; -- to make it accept len of PendingReview

ALTER TABLE Trading.Auctions
ADD CONSTRAINT CK_Auction_Status
CHECK (Status IN ('Draft', 'PendingReview', 'Live', 'Ended', 'Cancelled'));

ALTER TABLE Trading.Auctions
ADD CONSTRAINT DF_Auction_Status
DEFAULT 'PendingReview' FOR Status;

-- =============================== 3.9 ADD BuyNowPrice ===================================

ALTER TABLE Trading.Auctions
ADD BuyNowPrice DECIMAL(12,2) NULL;

-- WITH CHECK: the column is new, so all existing rows are NULL and cannot

ALTER TABLE Trading.Auctions
WITH CHECK
ADD CONSTRAINT CK_Auction_BuyNowPrice
CHECK (BuyNowPrice IS NULL OR BuyNowPrice > StartingPrice);

-- =============================== 3.10 ADD UNIQUE MOBILE ===================================
ALTER TABLE Users.Members
  ADD CONSTRAINT UQ_Member_Mobile UNIQUE (Mobile);

-- =============================== 3.11 ADD VerifiedAt - REMOVE IsVerified ===================================
ALTER TABLE Users.Members
ADD VerifiedAt DATETIME2(3) NULL;

ALTER TABLE Users.Members
DROP CONSTRAINT DF_Member_IsVerified;

ALTER TABLE Users.Members
DROP COLUMN IsVerified;

-- =============================== 3.12 CREATE SCHEMA Marketing ===================================
GO
CREATE SCHEMA Marketing;
GO

ALTER SCHEMA Marketing TRANSFER Trading.Auctions;
ALTER SCHEMA Marketing TRANSFER Trading.Bids;
ALTER SCHEMA Marketing TRANSFER Trading.AuctionFollows;
