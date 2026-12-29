-- Run from the repository root after schema.sql on an empty database.
\set ON_ERROR_STOP on
\copy users (user_id, username, email, registered_at, role) FROM 'data/users.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy mod_loader (loader_id, name, website) FROM 'data/mod_loader.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy mod (mod_id, title, slug, summary, description, license, created_at, updated_at, status) FROM 'data/mod.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy author (author_id, username, display_name, email, joined_at) FROM 'data/author.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy category (category_id, name, slug, parent_id) FROM 'data/category.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy game_version (game_version_id, version_label, release_date, is_latest) FROM 'data/game_version.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy review (review_id, mod_id, user_id, rating, comment, created_at) FROM 'data/review.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy mod_dependency (dependency_id, mod_id, depends_on_mod_id, dependency_type, min_version) FROM 'data/mod_dependency.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy mod_author (mod_id, author_id) FROM 'data/mod_author.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy mod_category (mod_id, category_id) FROM 'data/mod_category.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy mod_version (version_id, mod_id, loader_id, version_number, changelog, file_url, file_size, published_at, downloads_count) FROM 'data/mod_version.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy version_game (version_id, game_version_id) FROM 'data/version_game.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy modpack (modpack_id, title, slug, description, owner_user_id, created_at) FROM 'data/modpack.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy modpack_item (item_id, modpack_id, mod_id, version_id, added_at) FROM 'data/modpack_item.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy download (download_id, version_id, user_id, downloaded_at, ip_hash) FROM 'data/download.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- Explicit IDs were loaded from CSV; move identity sequences past the loaded values.
SELECT setval(pg_get_serial_sequence('users', 'user_id'), COALESCE((SELECT MAX(user_id) FROM users), 1));
SELECT setval(pg_get_serial_sequence('mod_loader', 'loader_id'), COALESCE((SELECT MAX(loader_id) FROM mod_loader), 1));
SELECT setval(pg_get_serial_sequence('mod', 'mod_id'), COALESCE((SELECT MAX(mod_id) FROM mod), 1));
SELECT setval(pg_get_serial_sequence('author', 'author_id'), COALESCE((SELECT MAX(author_id) FROM author), 1));
SELECT setval(pg_get_serial_sequence('category', 'category_id'), COALESCE((SELECT MAX(category_id) FROM category), 1));
SELECT setval(pg_get_serial_sequence('game_version', 'game_version_id'), COALESCE((SELECT MAX(game_version_id) FROM game_version), 1));
SELECT setval(pg_get_serial_sequence('review', 'review_id'), COALESCE((SELECT MAX(review_id) FROM review), 1));
SELECT setval(pg_get_serial_sequence('mod_dependency', 'dependency_id'), COALESCE((SELECT MAX(dependency_id) FROM mod_dependency), 1));
SELECT setval(pg_get_serial_sequence('mod_version', 'version_id'), COALESCE((SELECT MAX(version_id) FROM mod_version), 1));
SELECT setval(pg_get_serial_sequence('modpack', 'modpack_id'), COALESCE((SELECT MAX(modpack_id) FROM modpack), 1));
SELECT setval(pg_get_serial_sequence('modpack_item', 'item_id'), COALESCE((SELECT MAX(item_id) FROM modpack_item), 1));
SELECT setval(pg_get_serial_sequence('download', 'download_id'), COALESCE((SELECT MAX(download_id) FROM download), 1));
