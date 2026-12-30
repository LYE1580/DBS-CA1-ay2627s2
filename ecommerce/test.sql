
BEGIN;

-- ==========================================
-- TEST 1: CHECK TABLES EXIST
-- ==========================================

DO $$
BEGIN
    IF to_regclass('public.reviews') IS NULL THEN
        RAISE EXCEPTION 'TEST FAILED: reviews table does not exist.';
    END IF;

    IF to_regclass('public.comments') IS NULL THEN
        RAISE EXCEPTION 'TEST FAILED: comments table does not exist.';
    END IF;

    RAISE NOTICE 'TEST 1 PASSED: Both tables exist.';
END;
$$;


-- ==========================================
-- TEST 2: CHECK PRIMARY KEYS
-- ==========================================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.table_constraints
        WHERE table_schema = 'public'
          AND table_name = 'reviews'
          AND constraint_type = 'PRIMARY KEY'
    ) THEN
        RAISE EXCEPTION 'TEST FAILED: reviews primary key missing.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.table_constraints
        WHERE table_schema = 'public'
          AND table_name = 'comments'
          AND constraint_type = 'PRIMARY KEY'
    ) THEN
        RAISE EXCEPTION 'TEST FAILED: comments primary key missing.';
    END IF;

    RAISE NOTICE 'TEST 2 PASSED: Both primary keys exist.';
END;
$$;


-- ==========================================
-- TEST 3: CHECK FOREIGN KEYS
-- ==========================================

DO $$
DECLARE
    fk_count INTEGER;
BEGIN
    SELECT COUNT(*)
    INTO fk_count
    FROM information_schema.table_constraints
    WHERE table_schema = 'public'
      AND constraint_type = 'FOREIGN KEY'
      AND (
          (table_name = 'reviews'
           AND constraint_name IN (
               'fk_reviews_member',
               'fk_reviews_product'
           ))
          OR
          (table_name = 'comments'
           AND constraint_name IN (
               'fk_comment_review',
               'fk_comment_member',
               'fk_parent_comment'
           ))
      );

    IF fk_count <> 5 THEN
        RAISE EXCEPTION
            'TEST FAILED: Expected 5 foreign keys, found %.',
            fk_count;
    END IF;

    RAISE NOTICE 'TEST 3 PASSED: All 5 foreign keys exist.';
END;
$$;


-- ==========================================
-- TEST 4: CHECK RATING CONSTRAINT
-- ==========================================

DO $$
BEGIN
    BEGIN
        INSERT INTO reviews
            (member_id, product_id, rating, review_text)
        VALUES
            (-2147483648, -2147483648, 6, 'Invalid rating test');

        RAISE EXCEPTION 'TEST FAILED: Invalid rating was accepted.';

    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE
                'TEST 4 PASSED: Rating outside 1-5 was rejected.';
    END;
END;
$$;


-- ==========================================
-- TEST 5: CHECK FOREIGN KEY REJECTION
-- ==========================================

DO $$
BEGIN
    BEGIN
        INSERT INTO reviews
            (member_id, product_id, rating, review_text)
        VALUES
            (-2147483648, -2147483648, 5, 'Invalid FK test');

        RAISE EXCEPTION 'TEST FAILED: Invalid foreign keys were accepted.';

    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE
                'TEST 5 PASSED: Invalid foreign key references were rejected.';
    END;
END;
$$;


-- ==========================================
-- TEST 6: CHECK PARENT COMMENT CASCADE
-- ==========================================

DO $$
DECLARE
    test_member_id INTEGER;
    test_product_id INTEGER;
    test_review_id INTEGER;
    parent_id INTEGER;
    child_id INTEGER;
BEGIN
    SELECT id INTO test_member_id
    FROM member
    ORDER BY id
    LIMIT 1;

    SELECT id INTO test_product_id
    FROM product
    ORDER BY id
    LIMIT 1;

    IF test_member_id IS NULL OR test_product_id IS NULL THEN
        RAISE EXCEPTION
            'TEST FAILED: Need at least one member and one product.';
    END IF;

    INSERT INTO reviews
        (member_id, product_id, rating, review_text)
    VALUES
        (test_member_id, test_product_id, 5, 'Cascade test')
    RETURNING review_id INTO test_review_id;

    INSERT INTO comments
        (review_id, member_id, comment_text)
    VALUES
        (test_review_id, test_member_id, 'Parent comment')
    RETURNING comment_id INTO parent_id;

    INSERT INTO comments
        (review_id, member_id, parent_comment_id, comment_text)
    VALUES
        (test_review_id, test_member_id, parent_id, 'Child reply')
    RETURNING comment_id INTO child_id;

    DELETE FROM comments
    WHERE comment_id = parent_id;

    IF EXISTS (
        SELECT 1
        FROM comments
        WHERE comment_id = child_id
    ) THEN
        RAISE EXCEPTION
            'TEST FAILED: Child comment was not deleted.';
    END IF;

    RAISE NOTICE
        'TEST 6 PASSED: Deleting a parent comment deleted its reply.';
END;
$$;


-- ==========================================
-- TEST 7: CHECK REVIEW COMMENT CASCADE
-- ==========================================

DO $$
DECLARE
    test_member_id INTEGER;
    test_product_id INTEGER;
    test_review_id INTEGER;
    test_comment_id INTEGER;
BEGIN
    SELECT id INTO test_member_id
    FROM member
    ORDER BY id
    LIMIT 1;

    SELECT id INTO test_product_id
    FROM product
    ORDER BY id
    LIMIT 1;

    INSERT INTO reviews
        (member_id, product_id, rating, review_text)
    VALUES
        (test_member_id, test_product_id, 5, 'Review deletion test')
    RETURNING review_id INTO test_review_id;

    INSERT INTO comments
        (review_id, member_id, comment_text)
    VALUES
        (test_review_id, test_member_id, 'Comment to be deleted')
    RETURNING comment_id INTO test_comment_id;

    DELETE FROM reviews
    WHERE review_id = test_review_id;

    IF EXISTS (
        SELECT 1
        FROM comments
        WHERE comment_id = test_comment_id
    ) THEN
        RAISE EXCEPTION
            'TEST FAILED: Comment was not deleted with its review.';
    END IF;

    RAISE NOTICE
        'TEST 7 PASSED: Deleting a review deleted its comments.';
END;
$$;


-- ==========================================
-- END TESTING
-- ==========================================

ROLLBACK;
