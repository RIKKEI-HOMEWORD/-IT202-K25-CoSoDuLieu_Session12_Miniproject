DROP DATABASE IF EXISTS Social_Network_db;
CREATE DATABASE Social_Network_db;
USE Social_Network_db;

-- USERS
CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    user_password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- POSTS
CREATE TABLE posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- COMMENTS
CREATE TABLE comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT NOT NULL,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (post_id) REFERENCES posts(post_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- FRIENDS
CREATE TABLE friends (
    user_id INT NOT NULL,
    friend_id INT NOT NULL,
    status ENUM('pending', 'accepted') NOT NULL,

    PRIMARY KEY (user_id, friend_id),

    FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    FOREIGN KEY (friend_id) REFERENCES users(user_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- LIKES
CREATE TABLE likes (
    user_id INT NOT NULL,
    post_id INT NOT NULL,

    PRIMARY KEY (user_id, post_id),

    FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    FOREIGN KEY (post_id) REFERENCES posts(post_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- =========================================
-- DROP PROCEDURES IF EXISTS
-- =========================================

DROP PROCEDURE IF EXISTS insert_users;
DROP PROCEDURE IF EXISTS insert_posts;
DROP PROCEDURE IF EXISTS insert_comments;
DROP PROCEDURE IF EXISTS insert_friends;
DROP PROCEDURE IF EXISTS insert_likes;

-- =========================================
-- INSERT USERS
-- =========================================

DELIMITER $$

CREATE PROCEDURE insert_users()
BEGIN
    DECLARE i INT DEFAULT 1;

    WHILE i <= 500 DO

        INSERT INTO users(username, user_password, email)
        VALUES (
            CONCAT('user', i),
            CONCAT('pass', i),
            CONCAT('user', i, '@gmail.com')
        );

        SET i = i + 1;

    END WHILE;
END $$

DELIMITER ;

-- =========================================
-- INSERT POSTS
-- =========================================

DELIMITER $$

CREATE PROCEDURE insert_posts()
BEGIN
    DECLARE i INT DEFAULT 1;

    WHILE i <= 500 DO

        INSERT INTO posts(user_id, content)
        VALUES (
            FLOOR(1 + RAND() * 500),
            CONCAT('This is post number ', i)
        );

        SET i = i + 1;

    END WHILE;
END $$

DELIMITER ;

-- =========================================
-- INSERT COMMENTS
-- =========================================

DELIMITER $$

CREATE PROCEDURE insert_comments()
BEGIN
    DECLARE i INT DEFAULT 1;

    WHILE i <= 500 DO

        INSERT INTO comments(post_id, user_id, content)
        VALUES (
            FLOOR(1 + RAND() * 500),
            FLOOR(1 + RAND() * 500),
            CONCAT('Comment number ', i)
        );

        SET i = i + 1;

    END WHILE;
END $$

DELIMITER ;

-- =========================================
-- INSERT FRIENDS
-- =========================================

DELIMITER $$

CREATE PROCEDURE insert_friends()
BEGIN
    DECLARE i INT DEFAULT 1;
    DECLARE u1 INT;
    DECLARE u2 INT;

    WHILE i <= 500 DO

        SET u1 = FLOOR(1 + RAND() * 500);
        SET u2 = FLOOR(1 + RAND() * 500);

        IF u1 <> u2 THEN

            INSERT IGNORE INTO friends(user_id, friend_id, status)
            VALUES (
                LEAST(u1, u2),
                GREATEST(u1, u2),
                IF(RAND() > 0.5, 'accepted', 'pending')
            );

            SET i = i + 1;

        END IF;

    END WHILE;
END $$

DELIMITER ;

-- =========================================
-- INSERT LIKES
-- =========================================

DELIMITER $$

CREATE PROCEDURE insert_likes()
BEGIN
    DECLARE i INT DEFAULT 1;

    WHILE i <= 500 DO

        INSERT IGNORE INTO likes(user_id, post_id)
        VALUES (
            FLOOR(1 + RAND() * 500),
            FLOOR(1 + RAND() * 500)
        );

        SET i = i + 1;

    END WHILE;
END $$

DELIMITER ;

-- =========================================
-- CALL PROCEDURES
-- =========================================

CALL insert_users();
CALL insert_posts();
CALL insert_comments();
CALL insert_friends();
CALL insert_likes();


-- =====================================================
-- REQ-01: VIEW HIỂN THỊ THÔNG TIN NGƯỜI DÙNG AN TOÀN
-- =====================================================

CREATE OR REPLACE VIEW vw_UserInfo AS
SELECT
    user_id,
    username,
    email,
    created_at
FROM users;

-- =====================================================
-- REQ-02: VIEW THỐNG KÊ TƯƠNG TÁC BÀI VIẾT
-- =====================================================

CREATE OR REPLACE VIEW vw_PostStatistics AS
SELECT
    p.post_id,
    p.content AS post_content,
    u.username AS posted_by,

    COUNT(DISTINCT l.user_id) AS total_likes,

    COUNT(DISTINCT c.comment_id) AS total_comments

FROM posts p

JOIN users u
    ON p.user_id = u.user_id

LEFT JOIN likes l
    ON p.post_id = l.post_id

LEFT JOIN comments c
    ON p.post_id = c.post_id

GROUP BY
    p.post_id,
    p.content,
    u.username;
    
select * from vw_PostStatistics;

USE Social_Network_db;

-- =====================================================
-- REQ-03: ĐĂNG KÝ NGƯỜI DÙNG MỚI
-- =====================================================

DROP PROCEDURE IF EXISTS sp_RegisterUser;

DELIMITER $$

CREATE PROCEDURE sp_RegisterUser(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN

    DECLARE email_count INT;

    -- Kiểm tra email đã tồn tại chưa
    SELECT COUNT(*)
    INTO email_count
    FROM users
    WHERE email = p_email;

    -- Nếu email đã tồn tại
    IF email_count > 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Email da duoc su dung';

    ELSE

        -- Nếu hợp lệ thì thêm user mới
        INSERT INTO users(username, user_password, email)
        VALUES (
            p_username,
            p_password,
            p_email
        );

    END IF;

END $$

DELIMITER ;

-- =====================================================
-- REQ-04: ĐĂNG BÀI VIẾT MỚI
-- =====================================================

DROP PROCEDURE IF EXISTS sp_CreatePost;

DELIMITER $$

CREATE PROCEDURE sp_CreatePost(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_post_id INT
)
BEGIN

    -- Thêm bài viết
    INSERT INTO posts(user_id, content)
    VALUES (
        p_user_id,
        p_content
    );

    -- Lấy ID bài viết vừa tạo
    SET p_post_id = LAST_INSERT_ID();

END $$

DELIMITER ;

USE Social_Network_db;

-- =====================================================
-- REQ-05: LẤY DANH SÁCH BẠN BÈ PHÂN TRANG
-- =====================================================

DROP PROCEDURE IF EXISTS sp_GetFriendsPaged;

DELIMITER $$

CREATE PROCEDURE sp_GetFriendsPaged(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN

    SELECT
        u.user_id,
        u.username,
        u.email
    FROM friends f

    JOIN users u
        ON u.user_id =
            CASE
                WHEN f.user_id = p_user_id
                THEN f.friend_id
                ELSE f.user_id
            END

    WHERE
        (
            f.user_id = p_user_id
            OR
            f.friend_id = p_user_id
        )
        AND f.status = 'accepted'

    LIMIT p_limit
    OFFSET p_offset;

END $$

DELIMITER ;

CALL sp_GetFriendsPaged(5, 2, 0);

-- =====================================================
-- REQ-06: TỐI ƯU NEWSFEED
-- =====================================================

CREATE INDEX idx_post_created_at
ON posts(created_at);

