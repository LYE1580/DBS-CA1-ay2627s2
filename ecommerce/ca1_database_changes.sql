-- Resetting database (reversing changes)
DROP TABLE IF EXISTS reviews CASCADE;
DROP TABLE IF EXISTS comments CASCADE;
DROP PROCEDURE IF EXISTS create_review(INTEGER, INTEGER, INTEGER, TEXT);
DROP PROCEDURE IF EXISTS update_review(INTEGER, INTEGER, INTEGER, TEXT);
DROP PROCEDURE IF EXISTS delete_review(INTEGER, INTEGER);
DROP FUNCTION IF EXISTS get_reviews(INTEGER);
DROP PROCEDURE IF EXISTS create_comment(INTEGER, INTEGER, TEXT, INTEGER);
DROP PROCEDURE IF EXISTS delete_comment(INTEGER, INTEGER);
DROP FUNCTION IF EXISTS get_comments(INTEGER);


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
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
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

--CREATE STORED PROCEDURES/FUNCTIONS FOR REVIEWS
CREATE OR REPLACE PROCEDURE create_review(
    r_member_id INTEGER,
    r_product_id INTEGER,
    r_rating INTEGER,
    r_review_text TEXT DEFAULT NULL
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	IF(r_member_id IS NULL OR r_product_id IS NULL OR r_rating IS NULL)
	THEN
		RAISE EXCEPTION 'Review information is incomplete';
	ELSIF NOT EXISTS(SELECT 1 FROM product WHERE id = r_product_id)
	THEN
		RAISE EXCEPTION 'Product does not exist';
	END IF;
	
	IF NOT EXISTS (
	    SELECT 1
	    FROM sale_order_item i
		INNER JOIN sale_order o ON i.sale_order_id = o.id
	    WHERE o.status = 'COMPLETED' 
		AND i.product_id = r_product_id 
		AND o.member_id = r_member_id
	) THEN
	    RAISE EXCEPTION 'You do not have a completed order containing this product.';
	ELSE
		INSERT INTO reviews(member_id,product_id,rating,review_text)
		VALUES(r_member_id,r_product_id,r_rating,r_review_text);
	END IF;
END;
$$;


CREATE OR REPLACE PROCEDURE update_review(
	r_review_id INTEGER,
	r_rating INTEGER,
	r_member_id INTEGER,
	r_review_text TEXT DEFAULT NULL
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	IF(r_review_id IS NULL OR r_rating IS NULL OR r_member_id IS NULL)
	THEN
		RAISE EXCEPTION 'Review information is incomplete';
	END IF;

	IF NOT EXISTS(
		SELECT 1 
		FROM reviews
		WHERE review_id = r_review_id
		AND member_id = r_member_id
	) THEN
		RAISE EXCEPTION 'Review does not exist/does not belong to you';
	ELSE
		UPDATE reviews
		SET rating = r_rating,
			review_text = r_review_text,
			updated_at = CURRENT_TIMESTAMP
		WHERE review_id = r_review_id;
	END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE delete_review(
	r_review_id INTEGER,
	r_member_id INTEGER
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	IF NOT EXISTS(
		SELECT 1 
		FROM reviews
		WHERE review_id = r_review_id
		AND member_id = r_member_id
	) THEN
		RAISE EXCEPTION 'Review does not exist/does not belong to you';
	ELSE
		DELETE FROM reviews 
		WHERE review_id = r_review_id;
	END IF;
END;
$$;

CREATE OR REPLACE FUNCTION get_reviews(
    r_member_id INTEGER 
)
RETURNS SETOF reviews
LANGUAGE SQL
AS $$
    SELECT *
    FROM reviews
    WHERE member_id = r_member_id
    ORDER BY created_at DESC;
$$;

--CREATE STORED PROCEDURES/FUNCTIONS FOR COMMENTS
CREATE OR REPLACE PROCEDURE create_comment(
    c_review_id INTEGER,
    c_member_id INTEGER,
    c_comment_text TEXT,
    c_parent_comment_id INTEGER DEFAULT NULL	
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	IF EXISTS(
		SELECT 1 
		FROM reviews
		WHERE review_id = c_review_id
		AND member_id = c_member_id
		AND (c_parent_comment_id IS NULL OR EXISTS(SELECT 1 FROM comments WHERE review_id = c_review_id AND member_id = c_member_id AND comment_id = c_parent_comment_id))
	) THEN
		RAISE EXCEPTION 'You can only reply to other member''s comments';
	ELSIF c_parent_comment_id IS NOT NULL	
	THEN
		IF NOT EXISTS(
			SELECT 1
			FROM comments
			WHERE review_id = c_review_id
			AND comment_id = c_parent_comment_id
		)
		THEN
			RAISE EXCEPTION 'You cannot create a reply to this comment under this review';
		ELSE
			INSERT INTO comments(review_id,member_id,parent_comment_id,comment_text)
			VALUES (c_review_id,c_member_id,c_parent_comment_id,c_comment_text);
		END IF;	
	ELSE
		INSERT INTO comments(review_id,member_id,parent_comment_id,comment_text)
		VALUES (c_review_id,c_member_id,c_parent_comment_id,c_comment_text);
	END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE delete_comment(
	c_comment_id INTEGER,
	c_member_id INTEGER
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	IF NOT EXISTS(
		SELECT 1 
		FROM comments
		WHERE comment_id = c_comment_id
		AND member_id = c_member_id
	) THEN
		RAISE EXCEPTION 'Comment does not exist/does not belong to you';
	ELSE
	DELETE FROM comments
	WHERE comment_id = c_comment_id;
	END IF;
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