-- ============================================================================
-- CSCI 340 - Final Database Project
-- Project: Online Game Server Management System
-- Group: [Insert Group Number]
-- Members: Branden Nassour, Alex, Evan
-- ============================================================================

-- Drop tables in reverse dependency order if resetting an existing schema
DROP TABLE IF EXISTS connected_to CASCADE;
DROP TABLE IF EXISTS players CASCADE;
DROP TABLE IF EXISTS parties CASCADE;
DROP TABLE IF EXISTS game_servers CASCADE;
DROP TABLE IF EXISTS game_modes CASCADE;
DROP TABLE IF EXISTS regions CASCADE;

-- 1. Regions (Independent entity)
CREATE TABLE regions (
    region_id   SERIAL PRIMARY KEY,
    region      VARCHAR(50) NOT NULL UNIQUE,
    timezone    VARCHAR(50) NOT NULL
);

-- 2. Game Modes (Independent entity)
CREATE TABLE game_modes (
    gamemode_id     SERIAL PRIMARY KEY,
    game_mode_type  VARCHAR(50) NOT NULL UNIQUE,
    description     TEXT NOT NULL
);

-- 3. Game Servers (Depends on regions and game_modes via hosted_at & server_mode)
CREATE TABLE game_servers (
    server_id       SERIAL PRIMARY KEY,
    region_id       INT NOT NULL REFERENCES regions(region_id) ON DELETE RESTRICT,
    gamemode_id     INT NOT NULL REFERENCES game_modes(gamemode_id) ON DELETE RESTRICT,
    max_players     INT NOT NULL CHECK (max_players > 0),
    server_status   VARCHAR(20) NOT NULL CHECK (server_status IN ('online', 'offline', 'maintenance'))
);

-- 4. Parties (leader_id FK added after players table is created to avoid circular dependency)
CREATE TABLE parties (
    party_id        SERIAL PRIMARY KEY,
    leader_id       INT NOT NULL UNIQUE,
    max_party_size  INT NOT NULL CHECK (max_party_size BETWEEN 2 AND 16)
);

-- 5. Players (Depends on regions via located_in, and optionally parties via is_in)
CREATE TABLE players (
    player_id   SERIAL PRIMARY KEY,
    username    VARCHAR(30) NOT NULL UNIQUE,
    level       INT NOT NULL DEFAULT 1 CHECK (level >= 1),
    region_id   INT NOT NULL REFERENCES regions(region_id) ON DELETE RESTRICT,
    party_id    INT NULL REFERENCES parties(party_id) ON DELETE SET NULL
);

-- Add the 1:1 required "leads" foreign key from parties to players
ALTER TABLE parties
    ADD CONSTRAINT fk_parties_leader
    FOREIGN KEY (leader_id) REFERENCES players(player_id) ON DELETE CASCADE;

-- 6. Connected_To (Relationship table between players and game_servers with player_ping)
-- player_id is PK because a player can connect to at most one server at a time (Many-to-One)
CREATE TABLE connected_to (
    player_id   INT PRIMARY KEY REFERENCES players(player_id) ON DELETE CASCADE,
    server_id   INT NOT NULL REFERENCES game_servers(server_id) ON DELETE CASCADE,
    player_ping INT NOT NULL CHECK (player_ping >= 0)
);

-- ============================================================================
-- SAMPLE DATA POPULATION (At least 3 meaningful rows per table)
-- ============================================================================

INSERT INTO regions (region, timezone) VALUES
    ('NA-West', 'America/Los_Angeles'),
    ('NA-East', 'America/New_York'),
    ('EU-Central', 'Europe/Berlin'),
    ('AP-Northeast', 'Asia/Tokyo');

INSERT INTO game_modes (game_mode_type, description) VALUES
    ('Battle Royale', 'Last squad standing on a shrinking map with up to 100 players.'),
    ('Capture the Flag', 'Two teams compete to capture the enemy flag and return it to base.'),
    ('Ranked Arena', 'Competitive 5v5 tactical elimination matches with skill-based matchmaking.'),
    ('Co-op Survival', 'Four-player PvE mode defending objectives against waves of enemies.');

INSERT INTO game_servers (region_id, gamemode_id, max_players, server_status) VALUES
    (1, 1, 100, 'online'),       -- Server 1: NA-West, Battle Royale
    (1, 3, 10,  'online'),       -- Server 2: NA-West, Ranked Arena
    (2, 2, 24,  'online'),       -- Server 3: NA-East, Capture the Flag
    (3, 1, 100, 'maintenance'),  -- Server 4: EU-Central, Battle Royale
    (4, 4, 4,   'offline');      -- Server 5: AP-Northeast, Co-op Survival

-- Insert players first with party_id = NULL so party leaders exist
INSERT INTO players (username, level, region_id, party_id) VALUES
    ('ShadowViper',   42, 1, NULL), -- player_id 1 (Leader of Party 1)
    ('BlazeRunner',   35, 1, NULL), -- player_id 2 (Member of Party 1)
    ('FrostByte',     28, 1, NULL), -- player_id 3 (Member of Party 1)
    ('NightOwl99',    50, 2, NULL), -- player_id 4 (Leader of Party 2)
    ('PixelKnight',   19, 2, NULL), -- player_id 5 (Member of Party 2)
    ('NovaStrike',    61, 3, NULL), -- player_id 6 (Leader of Party 3)
    ('SoloWanderer',  24, 1, NULL), -- player_id 7 (Solo, no party)
    ('EchoDrift',     12, 4, NULL); -- player_id 8 (Offline, no party)

-- Create parties with required 1:1 leaders
INSERT INTO parties (leader_id, max_party_size) VALUES
    (1, 4), -- party_id 1 led by ShadowViper
    (4, 5), -- party_id 2 led by NightOwl99
    (6, 4); -- party_id 3 led by NovaStrike

-- Assign players (including leaders) to their active parties ("is_in")
UPDATE players SET party_id = 1 WHERE player_id IN (1, 2, 3);
UPDATE players SET party_id = 2 WHERE player_id IN (4, 5);
UPDATE players SET party_id = 3 WHERE player_id IN (6);

-- Connect active players to online game servers ("connected_to")
INSERT INTO connected_to (player_id, server_id, player_ping) VALUES
    (1, 1, 28),  -- ShadowViper on Server 1 (NA-West)
    (2, 1, 34),  -- BlazeRunner on Server 1 (NA-West)
    (3, 1, 41),  -- FrostByte on Server 1 (NA-West)
    (7, 2, 22),  -- SoloWanderer on Server 2 (NA-West)
    (4, 3, 19),  -- NightOwl99 on Server 3 (NA-East)
    (5, 3, 45),  -- PixelKnight on Server 3 (NA-East)
    (6, 1, 138); -- NovaStrike (EU player) playing cross-region on Server 1 (NA-West)
