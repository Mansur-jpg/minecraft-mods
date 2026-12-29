-- Сделано Биишевым Азаматом

BEGIN;

CREATE TABLE users (
    user_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username VARCHAR(100) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    registered_at TIMESTAMP NOT NULL DEFAULT NOW(),
    role VARCHAR(20) NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'moderator', 'admin'))
);

CREATE TABLE mod_loader (
    loader_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    website VARCHAR(255)
);

CREATE TABLE mod (
    mod_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    slug VARCHAR(255) NOT NULL UNIQUE,
    summary TEXT,
    description TEXT,
    license VARCHAR(50),
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP,
    status VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'blocked'))
);

CREATE TABLE review (
    review_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    mod_id INT NOT NULL REFERENCES mod(mod_id) ON DELETE CASCADE,
    user_id INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    UNIQUE (mod_id, user_id)
);

CREATE TABLE mod_dependency (
    dependency_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    mod_id INT NOT NULL REFERENCES mod(mod_id) ON DELETE CASCADE,
    depends_on_mod_id INT NOT NULL REFERENCES mod(mod_id) ON DELETE CASCADE,
    dependency_type VARCHAR(20) NOT NULL DEFAULT 'required' CHECK (dependency_type IN ('required', 'optional')),
    min_version VARCHAR(50),
    UNIQUE (mod_id, depends_on_mod_id),
    CHECK (mod_id != depends_on_mod_id)
);

CREATE TABLE author (
    author_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username VARCHAR(100) NOT NULL UNIQUE,
    display_name VARCHAR(255),
    email VARCHAR(255) UNIQUE,
    joined_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE TABLE mod_author (
    mod_id INT NOT NULL REFERENCES mod(mod_id) ON DELETE CASCADE,
    author_id INT NOT NULL REFERENCES author(author_id) ON DELETE CASCADE,
    PRIMARY KEY (mod_id, author_id)
);

CREATE TABLE category (
    category_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) NOT NULL UNIQUE,
    parent_id INT REFERENCES category(category_id) ON DELETE SET NULL
);

CREATE TABLE mod_category (
    mod_id INT NOT NULL REFERENCES mod(mod_id) ON DELETE CASCADE,
    category_id INT NOT NULL REFERENCES category(category_id) ON DELETE CASCADE,
    PRIMARY KEY (mod_id, category_id)
);

CREATE TABLE mod_version (
    version_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    mod_id INT NOT NULL REFERENCES mod(mod_id) ON DELETE CASCADE,
    loader_id INT NOT NULL REFERENCES mod_loader(loader_id) ON DELETE RESTRICT,
    version_number VARCHAR(50) NOT NULL,
    changelog TEXT,
    file_url VARCHAR(500) NOT NULL,
    file_size BIGINT CHECK (file_size >= 0),
    published_at TIMESTAMP NOT NULL DEFAULT NOW(),
    downloads_count INT NOT NULL DEFAULT 0 CHECK (downloads_count >= 0),
    UNIQUE (mod_id, loader_id, version_number)
);

CREATE TABLE game_version (
    game_version_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    version_label VARCHAR(20) NOT NULL UNIQUE,
    release_date DATE,
    is_latest BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE version_game (
    version_id INT NOT NULL REFERENCES mod_version(version_id) ON DELETE CASCADE,
    game_version_id INT NOT NULL REFERENCES game_version(game_version_id) ON DELETE CASCADE,
    PRIMARY KEY (version_id, game_version_id)
);

CREATE TABLE download (
    download_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    version_id INT NOT NULL REFERENCES mod_version(version_id) ON DELETE CASCADE,
    user_id INT REFERENCES users(user_id) ON DELETE SET NULL,
    downloaded_at TIMESTAMP NOT NULL DEFAULT NOW(),
    ip_hash VARCHAR(64)
);

CREATE TABLE modpack (
    modpack_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    slug VARCHAR(255) NOT NULL UNIQUE,
    description TEXT,
    owner_user_id INT NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE TABLE modpack_item (
    item_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    modpack_id INT NOT NULL REFERENCES modpack(modpack_id) ON DELETE CASCADE,
    mod_id INT NOT NULL REFERENCES mod(mod_id) ON DELETE CASCADE,
    version_id INT REFERENCES mod_version(version_id) ON DELETE SET NULL,
    added_at TIMESTAMP NOT NULL DEFAULT NOW(),
    UNIQUE (modpack_id, mod_id)
);



-- Позволить только одной версии игры быть последней
CREATE UNIQUE INDEX uq_game_version_is_latest ON game_version (is_latest) WHERE is_latest IS TRUE;

-- Поиск модов, зависящих от конкретного мода
CREATE INDEX idx_mod_dependency_depends_on_mod_id ON mod_dependency (depends_on_mod_id);

-- ПОиск версий мода на конкретную версию игры
CREATE INDEX idx_version_game_game_version_id ON version_game (game_version_id);

-- Поиск модов конкретного автора
CREATE INDEX idx_mod_author_author_id ON mod_author (author_id);

-- Поиск модпаков конкретного пользователя
CREATE INDEX idx_modpack_owner_user_id ON modpack (owner_user_id);

-- Поиск по категориям
CREATE INDEX idx_mod_category_category_id ON mod_category (category_id);
CREATE INDEX idx_category_parent_id ON category (parent_id) WHERE parent_id IS NOT NULL;

-- Поиск по сайтам
CREATE INDEX idx_mod_version_loader_id ON mod_version (loader_id);

-- Ускорение удаления мода
CREATE INDEX idx_modpack_item_mod_id ON modpack_item (mod_id);

-- Ускорение удаления пользователя
CREATE INDEX idx_review_user_id ON review (user_id);
CREATE INDEX idx_download_user_id ON download (user_id) WHERE user_id IS NOT NULL;

-- Ускорение удаления версии мода
CREATE INDEX idx_download_version_id ON download (version_id);
CREATE INDEX idx_modpack_item_version_id ON modpack_item (version_id) WHERE version_id IS NOT NULL;



-- Проверить существование version_id в mod_version перед определённым изменением modpack_item
CREATE OR REPLACE FUNCTION check_if_mod_version_version_id_exists()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_version_mod_id INT;
BEGIN
    SELECT mod_version.mod_id
    INTO v_version_mod_id
    FROM mod_version
    WHERE NEW.version_id = mod_version.version_id;

    IF FOUND AND NEW.mod_id IS DISTINCT FROM v_version_mod_id THEN
        RAISE EXCEPTION 'Версия мода version_id = % принадлежит моду mod_id = %, а не моду mod_id = %',
            NEW.version_id, v_version_mod_id, NEW.mod_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_modpack_item_check_if_version_id_exists
    BEFORE INSERT OR UPDATE OF mod_id, version_id
    ON modpack_item
    FOR EACH ROW
    WHEN (NEW.version_id IS NOT NULL)
    EXECUTE FUNCTION check_if_mod_version_version_id_exists();



-- Запретить попытку обновить mod_id в mod_version перед любым изменением mod_version
CREATE OR REPLACE FUNCTION prohibit_updating_mod_version_mod_id()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM modpack_item
        WHERE OLD.version_id = modpack_item.version_id AND NEW.mod_id IS DISTINCT FROM modpack_item.mod_id
    ) THEN
        RAISE EXCEPTION 'Невозможно изменить mod_id для версии мода version_id = %, так как на неё ссылаются строки из таблицы modpack_item с другим mod_id',
            OLD.version_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_mod_version_prohibit_attempting_to_update_mod_id
    BEFORE UPDATE OF mod_id
    ON mod_version
    FOR EACH ROW
    WHEN (NEW.mod_id IS DISTINCT FROM OLD.mod_id)
    EXECUTE FUNCTION prohibit_updating_mod_version_mod_id();



-- Обновить is_latest в game_version при определённых изменениях в game_version
CREATE OR REPLACE FUNCTION update_game_version_is_latest()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE game_version
    SET is_latest = FALSE
    WHERE is_latest AND NEW.game_version_id IS DISTINCT FROM game_version_id;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_game_version_update_is_latest
    BEFORE INSERT OR UPDATE OF is_latest
    ON game_version
    FOR EACH ROW
    WHEN (NEW.is_latest IS TRUE)
    EXECUTE FUNCTION update_game_version_is_latest();



-- Обновить updated_at в mod при любых изменениях в mod
CREATE OR REPLACE FUNCTION update_mod_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := NOW();
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_mod_update_updated_at
    BEFORE UPDATE
    ON mod
    FOR EACH ROW
    WHEN (OLD IS DISTINCT FROM NEW)
    EXECUTE FUNCTION update_mod_updated_at();



-- Обновить downloads_count в mod_version при определённых изменениях в download
CREATE OR REPLACE FUNCTION update_mod_version_downloads_count()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE mod_version
        SET downloads_count = downloads_count + 1
        WHERE NEW.version_id = version_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE mod_version
        SET downloads_count = GREATEST(downloads_count - 1, 0)
        WHERE OLD.version_id = version_id;
    ELSIF TG_OP = 'UPDATE' THEN
        IF NEW.version_id IS DISTINCT FROM OLD.version_id THEN
            UPDATE mod_version
            SET downloads_count = GREATEST(downloads_count - 1, 0)
            WHERE OLD.version_id = version_id;

            UPDATE mod_version
            SET downloads_count = downloads_count + 1
            WHERE NEW.version_id = version_id;
        END IF;
    END IF;

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_download_update_downloads_count
    AFTER INSERT OR DELETE OR UPDATE OF version_id
    ON download
    FOR EACH ROW
    EXECUTE FUNCTION update_mod_version_downloads_count();

COMMIT;
