-- ============================================================================
-- CSCI 340 - Final Database Project
-- Project: Online Game Server Management System
-- Group: [Insert Group Number]
-- Members: Branden Nassour, Alex [Last Name], Evan [Last Name]
-- ============================================================================

-- Q1: Find all 'online' servers in the 'NA-West' region, showing their game mode,
-- current connected player count, max capacity, and remaining available slots.
SELECT
    gs.server_id,
    gm.game_mode_type,
    COUNT(ct.player_id) AS current_players,
    gs.max_players,
    (gs.max_players - COUNT(ct.player_id)) AS available_slots
FROM game_servers gs
JOIN regions r ON gs.region_id = r.region_id
JOIN game_modes gm ON gs.gamemode_id = gm.gamemode_id
LEFT JOIN connected_to ct ON gs.server_id = ct.server_id
WHERE r.region = 'NA-West'
  AND gs.server_status = 'online'
GROUP BY gs.server_id, gm.game_mode_type, gs.max_players
ORDER BY gs.server_id ASC;

-- Q2: Summarize active server performance across all regions and game modes by
-- calculating total active players and average player ping (ms) per server.
SELECT
    r.region,
    gs.server_id,
    gm.game_mode_type,
    COUNT(ct.player_id) AS active_players,
    ROUND(AVG(ct.player_ping), 1) AS avg_ping_ms
FROM game_servers gs
JOIN regions r ON gs.region_id = r.region_id
JOIN game_modes gm ON gs.gamemode_id = gm.gamemode_id
JOIN connected_to ct ON gs.server_id = ct.server_id
GROUP BY r.region, gs.server_id, gm.game_mode_type
ORDER BY avg_ping_ms ASC, gs.server_id ASC;

-- Q3: List all active parties, the username of each party's leader, the current
-- number of members in the party, and how many open party slots remain.
SELECT
    pa.party_id,
    leader.username AS party_leader,
    COUNT(member.player_id) AS current_members,
    pa.max_party_size,
    (pa.max_party_size - COUNT(member.player_id)) AS open_slots
FROM parties pa
JOIN players leader ON pa.leader_id = leader.player_id
LEFT JOIN players member ON pa.party_id = member.party_id
GROUP BY pa.party_id, leader.username, pa.max_party_size
ORDER BY pa.party_id ASC;

-- Q4: Identify players with level >= 20 who are currently connected to an online
-- server without being in a party (potential solo recruits), along with their server and ping.
SELECT
    p.player_id,
    p.username,
    p.level,
    r.region AS home_region,
    gs.server_id,
    gm.game_mode_type,
    ct.player_ping
FROM players p
JOIN regions r ON p.region_id = r.region_id
JOIN connected_to ct ON p.player_id = ct.player_id
JOIN game_servers gs ON ct.server_id = gs.server_id
JOIN game_modes gm ON gs.gamemode_id = gm.gamemode_id
WHERE p.party_id IS NULL
  AND p.level >= 20
ORDER BY p.level DESC, p.username ASC;
