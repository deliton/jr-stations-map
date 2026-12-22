import sqlite3

COVERED_POPULAR = """
    SELECT l.name_ja, s.name_ja, c.name_ja FROM line_station ls
    JOIN line l ON l.id = ls.line_id JOIN station s ON s.id = ls.station_id JOIN line c ON c.id = ls.covered_by
    WHERE l.name_kind = 'popular' ORDER BY l.id, ls.seq
    """
HIDDEN_COVER = """
    SELECT l.name_ja, s.name_ja, IFNULL(c.name_ja, ls.covered_by) FROM line_station ls
    JOIN line l ON l.id = ls.line_id JOIN station s ON s.id = ls.station_id LEFT JOIN line c ON c.id = ls.covered_by
    WHERE ls.covered_by IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM line_station shown WHERE shown.line_id = ls.covered_by AND shown.station_id = ls.station_id
        AND shown.covered_by IS NULL
    ) ORDER BY l.id, ls.seq
    """
WITHOUT_LINE = """
    SELECT name_ja, id FROM station WHERE status = 'open' AND parent_id IS NULL AND NOT EXISTS (
        SELECT 1 FROM line_station ls WHERE ls.station_id = station.id AND ls.covered_by IS NULL
    ) ORDER BY id
    """


def problems(connection: sqlite3.Connection) -> list[str]:
    popular = [
        f"popular line {line} is hidden at {station} by {cover}"
        for line, station, cover in connection.execute(COVERED_POPULAR)
    ]
    hidden = [
        f"line {line} is hidden at {station} by {cover}, which is not shown there"
        for line, station, cover in connection.execute(HIDDEN_COVER)
    ]
    return popular + hidden


def without_line(connection: sqlite3.Connection) -> list[tuple[str, str]]:
    return connection.execute(WITHOUT_LINE).fetchall()
