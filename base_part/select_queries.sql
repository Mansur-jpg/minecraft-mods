-- 1. Каталог опубликованных модов с авторами, категориями,
-- загрузчиками и совместимыми версиями Minecraft.
SELECT DISTINCT
    m.mod_id,
    m.title AS mod_title,
    a.display_name AS author_name,
    c.name AS category_name,
    ml.name AS loader_name,
    gv.version_label AS game_version
FROM mod AS m
JOIN mod_author AS ma ON ma.mod_id = m.mod_id
JOIN author AS a ON a.author_id = ma.author_id
JOIN mod_category AS mc ON mc.mod_id = m.mod_id
JOIN category AS c ON c.category_id = mc.category_id
JOIN mod_version AS mv ON mv.mod_id = m.mod_id
JOIN mod_loader AS ml ON ml.loader_id = mv.loader_id
JOIN version_game AS vg ON vg.version_id = mv.version_id
JOIN game_version AS gv ON gv.game_version_id = vg.game_version_id
WHERE m.status = 'published'
ORDER BY m.title, a.display_name, c.name, ml.name, gv.version_label;

-- 2. Количество модов в каждой категории, включая пустые категории.
SELECT
    c.category_id,
    c.name AS category_name,
    COUNT(mc.mod_id) AS mod_count
FROM category AS c
LEFT JOIN mod_category AS mc ON mc.category_id = c.category_id
GROUP BY c.category_id, c.name
ORDER BY mod_count DESC, c.name;

-- 3. Средняя оценка и количество отзывов для каждого мода.
SELECT
    m.mod_id,
    m.title,
    ROUND(AVG(r.rating), 2) AS average_rating,
    COUNT(r.review_id) AS review_count
FROM mod AS m
LEFT JOIN review AS r ON r.mod_id = m.mod_id
GROUP BY m.mod_id, m.title
ORDER BY average_rating DESC NULLS LAST, review_count DESC, m.title;

-- 4. Моды со средней оценкой выше средней оценки всего каталога.
SELECT
    m.mod_id,
    m.title,
    AVG(r.rating)::NUMERIC(3,2) AS average_rating
FROM mod AS m
JOIN review AS r ON r.mod_id = m.mod_id
GROUP BY m.mod_id, m.title
HAVING AVG(r.rating) > (
    SELECT AVG(r2.rating)
    FROM review AS r2
)
ORDER BY average_rating DESC, m.title;

-- 5. Моды, у которых пока нет отзывов.
SELECT m.mod_id, m.title
FROM mod AS m
WHERE NOT EXISTS (
    SELECT 1
    FROM review AS r
    WHERE r.mod_id = m.mod_id
)
ORDER BY m.title;

-- 6. Пользователи, оставившие хотя бы один отзыв,
-- и количество их отзывов.
SELECT
    u.user_id,
    u.username,
    COUNT(r.review_id) AS review_count
FROM users AS u
JOIN review AS r ON r.user_id = u.user_id
GROUP BY u.user_id, u.username
HAVING COUNT(r.review_id) >= 1
ORDER BY review_count DESC, u.username;

-- 7. Состав модпаков с владельцем и выбранной версией каждого мода.
SELECT
    mp.modpack_id,
    mp.title AS modpack_title,
    u.username AS owner_username,
    m.title AS mod_title,
    mv.version_number
FROM modpack AS mp
JOIN users AS u ON u.user_id = mp.owner_user_id
JOIN modpack_item AS mi ON mi.modpack_id = mp.modpack_id
JOIN mod AS m ON m.mod_id = mi.mod_id
LEFT JOIN mod_version AS mv ON mv.version_id = mi.version_id
ORDER BY mp.title, m.title;

-- 8. Количество модов в каждом модпаке.
SELECT
    mp.modpack_id,
    mp.title,
    COUNT(mi.item_id) AS mod_count
FROM modpack AS mp
LEFT JOIN modpack_item AS mi ON mi.modpack_id = mp.modpack_id
GROUP BY mp.modpack_id, mp.title
ORDER BY mod_count DESC, mp.title;

-- 9. Список зависимостей: мод и мод, от которого он зависит.
SELECT
    source_mod.title AS mod_title,
    target_mod.title AS depends_on_title,
    md.dependency_type,
    md.min_version
FROM mod_dependency AS md
JOIN mod AS source_mod ON source_mod.mod_id = md.mod_id
JOIN mod AS target_mod ON target_mod.mod_id = md.depends_on_mod_id
ORDER BY source_mod.title, target_mod.title;

-- 10. Количество версий модов, совместимых с каждой версией Minecraft.
SELECT
    gv.game_version_id,
    gv.version_label,
    COUNT(DISTINCT vg.version_id) AS compatible_mod_versions
FROM game_version AS gv
LEFT JOIN version_game AS vg ON vg.game_version_id = gv.game_version_id
GROUP BY gv.game_version_id, gv.version_label
ORDER BY compatible_mod_versions DESC, gv.version_label;

-- 11. Количество скачиваний по загрузчикам.
SELECT
    ml.loader_id,
    ml.name AS loader_name,
    COUNT(d.download_id) AS download_count
FROM mod_loader AS ml
LEFT JOIN mod_version AS mv ON mv.loader_id = ml.loader_id
LEFT JOIN download AS d ON d.version_id = mv.version_id
GROUP BY ml.loader_id, ml.name
ORDER BY download_count DESC, ml.name;

-- 12. Количество скачиваний по месяцам.
SELECT
    DATE_TRUNC('month', d.downloaded_at)::DATE AS download_month,
    COUNT(*) AS download_count
FROM download AS d
GROUP BY DATE_TRUNC('month', d.downloaded_at)::DATE
ORDER BY download_month;

-- 13. Версии модов с размером файла выше среднего размера.
SELECT
    m.title AS mod_title,
    mv.version_number,
    mv.file_size
FROM mod_version AS mv
JOIN mod AS m ON m.mod_id = mv.mod_id
WHERE mv.file_size > (
    SELECT AVG(file_size)
    FROM mod_version
    WHERE file_size IS NOT NULL
)
ORDER BY mv.file_size DESC, m.title;

-- 14. Рейтинг модов внутри каждой категории.
WITH mod_ratings AS (
    SELECT
        c.category_id,
        c.name AS category_name,
        m.mod_id,
        m.title AS mod_title,
        AVG(r.rating)::NUMERIC(3,2) AS average_rating
    FROM category AS c
    JOIN mod_category AS mc ON mc.category_id = c.category_id
    JOIN mod AS m ON m.mod_id = mc.mod_id
    LEFT JOIN review AS r ON r.mod_id = m.mod_id
    GROUP BY c.category_id, c.name, m.mod_id, m.title
)
SELECT
    category_name,
    mod_title,
    average_rating,
    RANK() OVER (
        PARTITION BY category_id
        ORDER BY average_rating DESC NULLS LAST
    ) AS category_rank
FROM mod_ratings
ORDER BY category_name, category_rank, mod_title;

-- 15. Иерархия категорий от родительских к дочерним.
WITH RECURSIVE category_tree AS (
    SELECT
        category_id,
        name,
        parent_id,
        0 AS depth,
        ARRAY[name::TEXT] AS category_path
    FROM category
    WHERE parent_id IS NULL

    UNION ALL

    SELECT
        child.category_id,
        child.name,
        child.parent_id,
        parent.depth + 1,
        parent.category_path || child.name::TEXT
    FROM category AS child
    JOIN category_tree AS parent ON parent.category_id = child.parent_id
)
SELECT
    category_id,
    name,
    parent_id,
    depth,
    ARRAY_TO_STRING(category_path, ' > ') AS full_category_path
FROM category_tree
ORDER BY category_path;
