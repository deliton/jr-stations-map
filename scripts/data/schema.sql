PRAGMA user_version = 10;

CREATE TABLE operator (
    id TEXT PRIMARY KEY,
    qid TEXT NOT NULL UNIQUE,
    name_ja TEXT NOT NULL,
    name_en TEXT,
    is_jr INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE station (
    id TEXT PRIMARY KEY,
    name_ja TEXT,
    name_kana TEXT,
    name_en TEXT,
    name_romaji TEXT,
    lat REAL,
    lon REAL,
    prefecture_ja TEXT,
    prefecture_en TEXT,
    city_ja TEXT,
    city_en TEXT,
    station_numbers TEXT,
    telegraph_code TEXT,
    other_codes TEXT,
    opened_on TEXT,
    building_year INTEGER,
    about_ja TEXT,
    about_en TEXT,
    commons_category TEXT,
    apple_place_id TEXT,
    parent_id TEXT REFERENCES station (id),
    use_state TEXT,
    status TEXT NOT NULL CHECK (status IN ('open', 'planned', 'suspended', 'closed', 'removed', 'transferred', 'merged')),
    missing_since TEXT,
    replaced_by TEXT,
    source TEXT NOT NULL,
    license TEXT NOT NULL
);

CREATE INDEX station_location ON station (status, parent_id, lat, lon);

CREATE TABLE station_operator (
    station_id TEXT NOT NULL REFERENCES station (id),
    operator_id TEXT NOT NULL REFERENCES operator (id),
    PRIMARY KEY (station_id, operator_id)
);

CREATE TABLE line (
    id TEXT PRIMARY KEY,
    operator_id TEXT NOT NULL REFERENCES operator (id),
    name_kind TEXT NOT NULL CHECK (name_kind IN ('official', 'popular')),
    official_line_ja TEXT,
    name_ja TEXT NOT NULL,
    name_en TEXT,
    kind TEXT NOT NULL CHECK (kind IN ('conventional', 'shinkansen')),
    color TEXT,
    symbol TEXT,
    dest_ja TEXT,
    dest_en TEXT,
    toward_start_ja TEXT,
    toward_start_en TEXT,
    toward_end_ja TEXT,
    toward_end_en TEXT,
    qid TEXT
);

CREATE TABLE line_station (
    line_id TEXT NOT NULL REFERENCES line (id),
    station_id TEXT NOT NULL REFERENCES station (id),
    seq INTEGER NOT NULL,
    station_code TEXT,
    branch TEXT,
    covered_by TEXT REFERENCES line (id),
    PRIMARY KEY (line_id, station_id, seq)
);

CREATE INDEX line_station_by_station ON line_station (station_id);

CREATE TABLE line_branch (
    line_id TEXT NOT NULL REFERENCES line (id),
    id TEXT NOT NULL,
    from_station_id TEXT NOT NULL REFERENCES station (id),
    to_station_id TEXT REFERENCES station (id),
    PRIMARY KEY (line_id, id)
);

CREATE TABLE line_section (
    line_id TEXT NOT NULL REFERENCES line (id),
    seq INTEGER NOT NULL,
    official_line_id TEXT NOT NULL,
    from_station_id TEXT NOT NULL REFERENCES station (id),
    to_station_id TEXT NOT NULL REFERENCES station (id),
    PRIMARY KEY (line_id, seq)
);

CREATE TABLE line_shape (
    line_id TEXT NOT NULL REFERENCES line (id),
    zoom INTEGER NOT NULL,
    polyline TEXT NOT NULL,
    match TEXT NOT NULL CHECK (match IN ('name', 'nearby')),
    source TEXT NOT NULL,
    license TEXT NOT NULL,
    PRIMARY KEY (line_id, zoom)
);

CREATE TABLE line_track (
    id INTEGER PRIMARY KEY,
    line_id TEXT NOT NULL REFERENCES line (id),
    level INTEGER NOT NULL,
    south REAL NOT NULL,
    north REAL NOT NULL,
    west REAL NOT NULL,
    east REAL NOT NULL,
    polyline TEXT NOT NULL,
    lanes TEXT,
    source TEXT NOT NULL,
    license TEXT NOT NULL
);

CREATE INDEX line_track_area ON line_track (level, south, north, west, east);

CREATE TABLE station_pin (
    station_id TEXT PRIMARY KEY REFERENCES station (id),
    lat REAL NOT NULL,
    lon REAL NOT NULL,
    link TEXT
);

CREATE TABLE station_other_line (
    station_id TEXT NOT NULL REFERENCES station (id),
    operator_name_ja TEXT,
    operator_name_en TEXT,
    line_name_ja TEXT,
    line_name_en TEXT
);

CREATE TABLE place (
    id TEXT PRIMARY KEY,
    category TEXT NOT NULL,
    name_ja TEXT NOT NULL,
    name_en TEXT,
    name_formal TEXT,
    city_ja TEXT,
    city_en TEXT,
    lat REAL NOT NULL,
    lon REAL NOT NULL,
    founded TEXT,
    height_m REAL,
    heritage TEXT,
    summary_ja TEXT,
    summary_en TEXT,
    history_ja_md TEXT,
    history_en_md TEXT,
    hours_ja TEXT,
    hours_en TEXT,
    admission_ja TEXT,
    admission_en TEXT,
    notes_ja_md TEXT,
    notes_en_md TEXT,
    website TEXT,
    apple_place_id TEXT,
    osm_id TEXT,
    qid TEXT,
    source TEXT NOT NULL,
    license TEXT NOT NULL
);

CREATE TABLE station_place (
    station_id TEXT NOT NULL REFERENCES station (id),
    place_id TEXT NOT NULL REFERENCES place (id),
    distance_m INTEGER NOT NULL,
    walk_min INTEGER,
    via_station_id TEXT REFERENCES station (id),
    stops INTEGER,
    rank INTEGER NOT NULL,
    ferry_min INTEGER,
    CHECK (walk_min IS NOT NULL OR ferry_min IS NOT NULL),
    PRIMARY KEY (station_id, place_id)
);

CREATE INDEX station_place_by_place ON station_place (place_id);

CREATE TABLE photo (
    id TEXT NOT NULL,
    owner_type TEXT NOT NULL CHECK (owner_type IN ('station', 'place')),
    owner_id TEXT NOT NULL,
    position INTEGER NOT NULL,
    caption_ja TEXT,
    caption_en TEXT,
    url_960 TEXT NOT NULL,
    url_1920 TEXT,
    width INTEGER NOT NULL,
    height INTEGER NOT NULL,
    author TEXT NOT NULL,
    author_url TEXT,
    license TEXT NOT NULL,
    license_url TEXT,
    source_url TEXT NOT NULL,
    checked_at TEXT NOT NULL,
    PRIMARY KEY (owner_type, owner_id, id)
);

CREATE TABLE story (
    id TEXT PRIMARY KEY,
    title_ja TEXT,
    title_en TEXT,
    intro_ja TEXT,
    intro_en TEXT,
    today_ja TEXT,
    today_en TEXT,
    source_ids TEXT NOT NULL
);

CREATE TABLE story_event (
    story_id TEXT NOT NULL REFERENCES story (id),
    year_text TEXT NOT NULL,
    sort_year INTEGER NOT NULL,
    body_ja TEXT NOT NULL,
    body_en TEXT
);

CREATE TABLE glossary_term (
    story_id TEXT NOT NULL REFERENCES story (id),
    term_ja TEXT NOT NULL,
    term_en TEXT,
    explanation_ja TEXT NOT NULL,
    explanation_en TEXT
);

CREATE TABLE town (
    id TEXT PRIMARY KEY,
    name_ja TEXT NOT NULL,
    name_en TEXT,
    source_url TEXT NOT NULL,
    history_url TEXT NOT NULL,
    revision INTEGER NOT NULL,
    license TEXT NOT NULL
);

CREATE TABLE town_event (
    town_id TEXT NOT NULL REFERENCES town (id),
    seq INTEGER NOT NULL,
    year INTEGER NOT NULL,
    body_ja TEXT NOT NULL,
    body_en TEXT,
    source_id TEXT NOT NULL,
    PRIMARY KEY (town_id, seq)
);

CREATE TABLE town_highlight (
    town_id TEXT NOT NULL REFERENCES town (id),
    seq INTEGER NOT NULL,
    title_ja TEXT,
    title_en TEXT,
    body_ja TEXT NOT NULL,
    body_en TEXT,
    source_id TEXT NOT NULL,
    PRIMARY KEY (town_id, seq)
);

CREATE TABLE station_town (
    station_id TEXT PRIMARY KEY REFERENCES station (id),
    town_id TEXT NOT NULL REFERENCES town (id)
);

CREATE TABLE station_event (
    station_id TEXT NOT NULL REFERENCES station (id),
    seq INTEGER NOT NULL,
    year INTEGER NOT NULL,
    body_ja TEXT NOT NULL,
    body_en TEXT,
    source_id TEXT NOT NULL,
    PRIMARY KEY (station_id, seq)
);

CREATE TABLE station_glossary_term (
    station_id TEXT NOT NULL REFERENCES station (id),
    seq INTEGER NOT NULL,
    term_ja TEXT NOT NULL,
    term_reading TEXT,
    term_en TEXT,
    body_ja TEXT NOT NULL,
    body_en TEXT,
    source_id TEXT NOT NULL,
    PRIMARY KEY (station_id, seq)
);

CREATE TABLE text_notice (
    id INTEGER PRIMARY KEY,
    body_ja TEXT NOT NULL,
    body_en TEXT
);

CREATE TABLE text_source (
    owner_type TEXT NOT NULL CHECK (owner_type IN ('station', 'town', 'place')),
    owner_id TEXT NOT NULL,
    source_id TEXT NOT NULL,
    title TEXT NOT NULL,
    url TEXT NOT NULL,
    history_url TEXT NOT NULL,
    revision INTEGER NOT NULL,
    revision_time TEXT,
    license TEXT NOT NULL,
    license_url TEXT NOT NULL,
    notice_id INTEGER NOT NULL REFERENCES text_notice (id),
    PRIMARY KEY (owner_type, owner_id, source_id)
);

CREATE TABLE dataset_meta (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
);

CREATE VIRTUAL TABLE station_search USING fts5 (
    station_id UNINDEXED,
    name_ja,
    name_kana,
    name_en,
    name_romaji,
    tokenize = 'unicode61 remove_diacritics 2'
);

CREATE VIRTUAL TABLE line_search USING fts5 (
    line_id UNINDEXED,
    name_ja,
    name_kana,
    name_romaji,
    name_en,
    tokenize = 'unicode61 remove_diacritics 2'
);

CREATE VIRTUAL TABLE place_search USING fts5 (
    place_id UNINDEXED,
    name_ja,
    name_formal,
    name_kana,
    name_romaji,
    name_en,
    tokenize = 'unicode61 remove_diacritics 2'
);
