(1) The four schemas

(1) Users Members, Cities, Employees	People and places. An employee is a member first, so it sits next to Members.
(2) Inventory	Warehouses, Categories, Items, ItemPhotos	The physical goods and the catalogue.
(3) Trading	Auctions, Bids, AuctionFollows	The auction activity itself.
(4) Financial	Wallets	Money is isolated, so the finance team can be granted one schema without seeing the rest.

Schemas organise names, separate permissions, and give each area one responsibility.

=================================================================================================================================

(2) Relationship types in BidNile

1:1: Member ↔ Wallet  -  Wallets.MemberId  is  NOT NULL ,  UNIQUE  and an FK.

1:1: Warehouse ↔ its manager  - Warehouses.ManagerId  is  UNIQUE , with an FK to  Employees(MemberId) .

1:N: City → Members, Category → Items, Item → Auctions, Auction → Bids The FK sits in the "N" table.

Two 1:N to different tables from one table: Item → seller and inspector 
Two columns:  SellerId  (to Members) and  InspectorId  (to Employees), plus a  CHECK  that they differ.

M:N: Members ↔ Auctions through bidding 
The  Bids  table. It has its own  Id  because a member can bid on the same auction many times, and it carries data (amount, time, IP).

M:N: Members ↔ Auctions through following 
The  AuctionFollows  table with  UNIQUE (MemberId, AuctionId) , so nobody follows the same auction twice.

Recursive: a member invites a member, a category has a parent category 
Members.InvitedById  and  Categories.ParentCategoryCode . Both are nullable FKs to their own table, with a  CHECK  that a row cannot point to itself.

Circular: Warehouse ↔ Employee 
An employee works in a warehouse, and a warehouse is managed by an employee. Solved with  ALTER TABLE  after both tables exist, and with  NOCHECK  during the first data load.

Weak entity: Item photo 
Identified by item plus position:  UNIQUE (ItemId, Position) , a  CHECK  from 1 to 20, and  ON DELETE CASCADE .

For  ItemPhotos  we used a separate  Id  as the PK. The textbook form of a weak entity is a composite PK  (ItemId, Position) . What we built has the same meaning, using  UNIQUE  instead of a composite PK, so say that if you are asked.

=================================================================================================================================

(3) Data type choices
GUID for members: The mobile app generates the ID before the request reaches the server, which IDENTITY cannot do.
A GUID is globally unique with no coordination between devices, and the server falls back to NEWID() if the app sends none.
The cost is 16 bytes instead of 4.
BIGINT for bids: Hundreds of millions of bids a year, and the counter passes 2.1 billion within a few years. That is exactly the limit of INT.

FLOAT for GPS: The brief says these are approximate measurements with many decimals. FLOAT gives about 15 significant digits, which is plenty.

DECIMAL for money: FLOAT is approximate and cannot represent 0.1 exactly, so sums drift. A balance must be exact to the cent.
DECIMAL(12,2) also matches the stated maximum of 9,999,999,999.99.

DATETIMEOFFSET for auctions: Members are in Cairo (+02:00), Riyadh (+03:00) and Dubai (+04:00), and start and end must keep their offset.

=================================================================================================================================

(4) Why the circular relationship cannot be created inside CREATE TABLE
An FK inside CREATE TABLE requires the referenced table to already exist at execution time.
EXAMPLE: Employees references Warehouses, and Warehouses references Employees.
Whichever you create first points at a table that does not exist yet, so it fails.
The fix is to create both tables without that FK, then run ALTER TABLE ... ADD CONSTRAINT once both exist.

=================================================================================================================================


(5) The order the tables were filled in, and why

#	Table				Why it goes here
1	Users.Cities			References nothing.
2	Users.Members			References Cities. Inviters are inserted before the members they invited
3	Inventory.Warehouses		References Cities, and Employees 
4	Users.Employees			References Members and Warehouses.
5	Financial.Wallets		References Members only.
6	Inventory.Categories		References itself, so parent categories (100, 200) come before their children (110, 210).
7	Inventory.Items			References Categories, Warehouses, Employees (inspector) and Members (seller).
8	Inventory.ItemPhotos		References Items.
9	Marketing.Auctions		References Items.
10	Marketing.Bids			References Auctions and Members.
11	Marketing.AuctionFollows	References Members and Auctions.

=================================================================================================================================
(6) The errors in 3.6 and 3.11, and how you fixed them.

3.6: MaxItems to the smallest type that fits

- Error: ALTER COLUMN MaxItems SMALLINT is rejected because CK_Warehouse_Capacity depends on the column.
- SQL Server refuses to change a column's data type while a constraint is attached to it.
- Fix: drop the constraint, change the type, add the constraint back with the same rule (> 0)

----------

3.11: add VerifiedAt, remove IsVerified

- Error: DROP COLUMN IsVerified fails because DF_Member_IsVerified, the default constraint created with the table, depends on that column.
- SQL Server will not drop a column that still has a constraint on it.
- Fix: drop the default first, then the column

=================================================================================================================================

Input: nums = [1, 2, 3, 4], n = 4

answer[i] = (product of everything left of i) * (product of everything right of i)

prefix[i] = product of nums[0..i-1] (empty product = 1)
suffix[i] = product of nums[i+1..n-1] (empty product = 1)

Pass 1: left to right (prefix)

Start: prefix = 1, answer = [0, 0, 0, 0]

i	        nums[i]	    prefix used (answer[i] = prefix)	prefix after (prefix *= nums[i])	answer so far
0	        1	                    1	                        1 * 1 = 1	                     [1, 0, 0, 0]
1	        2	                    1	                        1 * 2 = 2	                     [1, 1, 0, 0]
2	        3	                    2	                        2 * 3 = 6	                     [1, 1, 2, 0]
3	        4	                    6	                        6 * 4 = 24	                     [1, 1, 2, 6]

Prefix values per index: [1, 1, 2, 6]


====================================================================================================================

Pass 2: right to left (suffix)

Start: suffix = 1

i       nums[i]	answer[i] before	suffix used	answer[i]       after (*= suffix)	    suffix after (suffix *= nums[i])
3       4	        6	                1	                       6 * 1 = 6	          1 * 4 = 4
2       3	        2	                4	                       2 * 4 = 8	          4 * 3 = 12
1       2	        1	                12	                       1 * 12 = 12	          12 * 2 = 24
0       1	        1	                24	                       1 * 24 = 24	          24 * 1 = 24

Suffix values per index: [24, 12, 4, 1]

====================================================================================================================

Combined view
i       nums[i]   	prefix (left product)	suffix (right product)	    prefix * suffix
0       1	              1	                        24	                     24
1       2	              1	                        12	                     12
2       3	              2	                        4	                     8
3       4	              6	                        1	                     6


Result  answer = [24, 12, 8, 6]

Matches the expected output.

Complexity
Time: O(n), two passes
Extra space: O(1), only prefix and suffix (output array not counted)


