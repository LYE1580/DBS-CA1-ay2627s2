-- DELETE TABLES (FOR RESETTING SELF-MADE TABLES)
DROP TABLE IF EXISTS comments CASCADE;
DROP TABLE IF EXISTS reviews CASCADE;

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

--CREATE STORED PROCEDURES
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


--CREATE OR REPLACE PROCEDURE update_review(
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
	DELETE FROM reviews 
	WHERE review_id = r_review_id;
END;
$$;

CREATE OR REPLACE PROCEDURE get_reviews(
	r_review_id INTEGER
)
LANGUAGE PLPGSQL
AS $$
BEGIN
	SELECT * FROM reviews
	WHERE review_id = r_review_id;
END;
$$;

CREATE OR REPLACE PROCEDURE create_comment()

-- CREATE OR REPLACE PROCEDURE get_comments()

-- CREATE OR REPLACE PROCEDURE delete_comments()