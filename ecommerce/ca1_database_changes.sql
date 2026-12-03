--DELETE TABLES(FOR RESETTING self-made TABLES)
DROP TABLE IF EXISTS reviews CASCADE;
DROP TABLE IF EXISTS comments CASCADE;

--Create Review table
CREATE TABLE "reviews" (
"id" BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
"product_name" VARCHAR(255),
"made_by" INT NOT NULL,
"rating" INT NOT NULL,
"review_text" VARCHAR(255),
"last_update" TIMESTAMP
);

--Create Comments table
CREATE TABLE "comments"(
"user_id" INT NOT NULL,
"username" VARCHAR(50),
"comment" VARCHAR(1000)
);

--Create Foreign keys
-- ALTER TABLE reviews ADD CONSTRAINT 