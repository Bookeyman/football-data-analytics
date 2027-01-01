-- Indexes extracted from the current FA_Premier_League.db schema.
-- Snapshot: FA_Premier_League.db; 7 indexes, including indexes for player source identifiers.
-- Snapshot: FA_Premier_League.db; 7 indexes, including indexes for player source IDs.
CREATE INDEX idx_matches_season_round ON Matches(season, match_round);
CREATE INDEX idx_players_name_nocase ON Players(player_name COLLATE NOCASE);
CREATE INDEX idx_players_sofascore_id ON Players(sofascore_player_id);
CREATE INDEX idx_players_xglab_id ON Players(xglab_player_id);
CREATE INDEX idx_playerteams_player_team_contract ON PlayerTeams(player_id, team_id, contract_start, contract_end);
CREATE INDEX idx_standings_season_team ON Standings(season, team_id);
CREATE INDEX idx_standings_team_place ON Standings(team_id, place);
