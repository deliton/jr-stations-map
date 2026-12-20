PRAGMA user_version = 1;

CREATE TABLE operator (
    id TEXT PRIMARY KEY,
    qid TEXT NOT NULL UNIQUE,
    name_ja TEXT NOT NULL,
    name_en TEXT NOT NULL,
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
    prefecture TEXT,
    city_ja TEXT,
    city_en TEXT,
    station_numbers TEXT,
    telegraph_code TEXT,
    other_codes TEXT,
    opened_on TEXT,
    building_year INTEGER,
    about_en TEXT,
    about_ja TEXT,
    commons_category TEXT,
    apple_place_id TEXT,
    parent_id TEXT REFERENCES station (id),
    use_state TEXT,
    status TEXT NOT NULL CHECK (status IN ('open', 'planned', 'suspended', 'closed')),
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
    official_line_ja TEXT,
    name_ja TEXT NOT NULL,
    name_en TEXT NOT NULL,
    kind TEXT NOT NULL CHECK (kind IN ('conventional', 'shinkansen')),
    color TEXT,
    symbol TEXT,
    dest_en TEXT,
    toward_start_en TEXT,
    toward_end_en TEXT,
    qid TEXT
);

CREATE TABLE line_station (
    line_id TEXT NOT NULL REFERENCES line (id),
    station_id TEXT NOT NULL REFERENCES station (id),
    seq INTEGER NOT NULL,
    station_code TEXT,
    branch TEXT,
    PRIMARY KEY (line_id, station_id, seq)
);

CREATE INDEX line_station_by_station ON line_station (station_id);

CREATE TABLE line_shape (
    line_id TEXT NOT NULL REFERENCES line (id),
    zoom INTEGER NOT NULL,
    polyline TEXT NOT NULL,
    match TEXT NOT NULL CHECK (match IN ('name', 'nearby')),
    source TEXT NOT NULL,
    license TEXT NOT NULL,
    PRIMARY KEY (line_id, zoom)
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
    name_ja TEXT,
    name_en TEXT,
    name_formal TEXT,
    lat REAL NOT NULL,
    lon REAL NOT NULL,
    founded TEXT,
    height_m REAL,
    heritage TEXT,
    summary_en TEXT,
    history_md TEXT,
    hours_text TEXT,
    admission_text TEXT,
    notes_md TEXT,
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
    walk_min INTEGER NOT NULL,
    via_station_id TEXT REFERENCES station (id),
    stops INTEGER,
    rank INTEGER NOT NULL,
    PRIMARY KEY (station_id, place_id)
);

CREATE TABLE photo (
    id TEXT NOT NULL,
    owner_type TEXT NOT NULL CHECK (owner_type IN ('station', 'place')),
    owner_id TEXT NOT NULL,
    position INTEGER NOT NULL,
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
    title_en TEXT NOT NULL,
    intro_en TEXT
);

CREATE TABLE story_event (
    story_id TEXT NOT NULL REFERENCES story (id),
    year_text TEXT NOT NULL,
    sort_year INTEGER NOT NULL,
    body_en TEXT NOT NULL
);

CREATE TABLE glossary_term (
    story_id TEXT NOT NULL REFERENCES story (id),
    term_en TEXT NOT NULL,
    term_ja TEXT,
    explanation_en TEXT NOT NULL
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
    tokenize = 'unicode61 remove_diacritics 2'
);
