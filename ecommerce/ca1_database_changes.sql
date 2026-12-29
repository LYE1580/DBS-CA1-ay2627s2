-- DELETE TABLES (FOR RESETTING SELF-MADE TABLES)
DROP TABLE IF EXISTS comments CASCADE;
DROP TABLE IF EXISTS reviews CASCADE;
DROP PROCEDURE IF EXISTS get_comments(INTEGER);
DROP PROCEDURE IF EXISTS get_reviews(INTEGER);

-- CREATE REVIEWS TABLE
CREATE TABLE reviews (
    review_id SERIAL PRIMARY KEY,
    member_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    rating INTEGER NOT NULL,
    review_text TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_reviews_rating
        CHECK (rating BETWEEN 1 AND 5)
);

-- CREATE COMMENTS TABLE
CREATE TABLE comments (
    comment_id SERIAL PRIMARY KEY,
    review_id INTEGER NOT NULL,
    member_id INTEGER NOT NULL,
    parent_comment_id INTEGER,
    comment_text TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	depth INTEGER
);

-- CREATE REVIEWS FOREIGN KEYS
ALTER TABLE reviews
ADD CONSTRAINT fk_reviews_member
FOREIGN KEY (member_id)
REFERENCES member(id);

ALTER TABLE reviews
ADD CONSTRAINT fk_reviews_product
FOREIGN KEY (product_id)
REFERENCES product(id);

-- CREATE COMMENTS FOREIGN KEYS
ALTER TABLE comments
ADD CONSTRAINT fk_comment_review
FOREIGN KEY (review_id)
REFERENCES reviews(review_id)
ON DELETE CASCADE;

ALTER TABLE comments
ADD CONSTRAINT fk_comment_member
FOREIGN KEY (member_id)
REFERENCES member(id)
ON DELETE CASCADE;

ALTER TABLE comments
ADD CONSTRAINT fk_parent_comment
FOREIGN KEY (parent_comment_id)
REFERENCES comments(comment_id)
ON DELETE CASCADE;

--CREATE STORED PROCEDURES FOR REVIEWS
CREATE OR REPLACE PROCEDURE create_review(
    r_member_id INTEGER,
    r_product_id INTEGER,
    r_rating INTEGER,
    r_review_text TEXT DEFAULT NULL
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	INSERT INTO reviews(member_id,product_id,rating,review_text)
	VALUES (r_member_id,r_product_id,r_rating,r_review_text);
END;
$$;


CREATE OR REPLACE PROCEDURE update_review(
	r_review_id INTEGER,
	r_rating INTEGER,
	r_review_text TEXT DEFAULT NULL
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	UPDATE reviews
	SET rating = r_rating,
		review_text = r_review_text,
		updated_at = CURRENT_TIMESTAMP
	WHERE review_id = r_review_id;
END;
$$;

CREATE OR REPLACE PROCEDURE delete_review(
	r_review_id INTEGER
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	DELETE FROM comments
	WHERE review_id = r_review_id;

	DELETE FROM reviews 
	WHERE review_id = r_review_id;
END;
$$;

CREATE OR REPLACE FUNCTION get_reviews(
    r_review_id INTEGER DEFAULT NULL
)
RETURNS SETOF reviews
LANGUAGE SQL
AS $$
    SELECT *
    FROM reviews
    WHERE r_review_id IS NULL
       OR review_id = r_review_id
    ORDER BY created_at DESC;
$$;

--CREATE STORED PROCEDURES FOR COMMENTS
CREATE OR REPLACE PROCEDURE create_comment(
    c_review_id INTEGER,
    c_member_id INTEGER,
    c_comment_text TEXT,
    c_parent_comment_id INTEGER DEFAULT NULL	
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	INSERT INTO comments(review_id,member_id,parent_comment_id,comment_text)
	VALUES (c_review_id,c_member_id,c_parent_comment_id,c_comment_text);
END;
$$;

CREATE OR REPLACE PROCEDURE delete_comment(
	c_comment_id INTEGER
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	DELETE FROM comments
	WHERE comment_id = c_comment_id;
END;
$$;

CREATE OR REPLACE FUNCTION get_comments(
    c_review_id INTEGER
)
RETURNS TABLE (
    comment_id INTEGER,
    review_id INTEGER,
    member_id INTEGER,
    parent_comment_id INTEGER,
    comment_text TEXT,
    created_at TIMESTAMP,
    depth INTEGER
)
LANGUAGE SQL
AS $$
    WITH RECURSIVE comment_tree AS (

        -- Retrieve top-level comments
        SELECT
            c.comment_id,
            c.review_id,
            c.member_id,
            c.parent_comment_id,
            c.comment_text,
            c.created_at,
            0 AS depth,
            ARRAY[c.comment_id] AS comment_path
        FROM comments c
        WHERE c.review_id = c_review_id
          AND c.parent_comment_id IS NULL

        UNION ALL

        -- Retrieve replies to existing comments
        SELECT
            child.comment_id,
            child.review_id,
            child.member_id,
            child.parent_comment_id,
            child.comment_text,
            child.created_at,
            parent.depth + 1 AS depth,
            parent.comment_path || child.comment_id
        FROM comments child
        INNER JOIN comment_tree parent
            ON child.parent_comment_id = parent.comment_id
        WHERE child.review_id = c_review_id
    )

    SELECT
        comment_id,
        review_id,
        member_id,
        parent_comment_id,
        comment_text,
        created_at,
        depth
    FROM comment_tree
    ORDER BY comment_path;
$$;