
-- =========================================================
-- CA1: CONSOLIDATED REVIEW AND COMMENT TEST SCRIPT
-- PostgreSQL
-- =========================================================


-- =========================================================
-- 1. INSERT SAMPLE REVIEWS
-- =========================================================

INSERT INTO reviews
    (member_id, product_id, rating, review_text)
VALUES
    (1, 1, 5, 'Excellent product. Good quality and worth the price.'),
    (2, 1, 4, 'Good product, but delivery took longer than expected.'),
    (3, 2, 3, 'Average quality. It works as expected.'),
    (1, 3, 2, 'The product did not meet my expectations.'),
    (2, 3, 5, 'Very satisfied with this purchase!');


SELECT *
FROM reviews
ORDER BY review_id;


-- =========================================================
-- 2. INSERT SAMPLE COMMENTS
-- =========================================================

INSERT INTO comments
    (review_id, member_id, parent_comment_id, comment_text)
VALUES
    -- Review 1
    (1, 2, NULL, 'I agree! This product is really good.'),
    (1, 3, NULL, 'Would you recommend this product?'),
    (1, 1, 1, 'Thank you for your feedback!'),
    (1, 2, 3, 'Glad you found it useful.'),

    -- Review 2
    (2, 1, NULL, 'I had the same delivery experience.'),
    (2, 3, NULL, 'Was the product quality still good?'),
    (2, 2, 6, 'Yes, the product quality was good.'),

    -- Review 3
    (3, 1, NULL, 'What would you improve about it?'),
    (3, 3, 8, 'The build quality could be better.');


SELECT *
FROM comments
ORDER BY comment_id;


-- =========================================================
-- 3. FIND VALID REVIEW TEST DATA
-- =========================================================

-- Find member/product combinations with completed orders.

SELECT DISTINCT
    o.member_id,
    i.product_id,
    o.status
FROM sale_order o
INNER JOIN sale_order_item i
    ON o.id = i.sale_order_id
WHERE o.status = 'COMPLETED';


-- =========================================================
-- 4. TEST create_review: VALID COMPLETED ORDER
-- =========================================================

-- Automatically select a member/product combination
-- with a completed order.

DO $$
DECLARE
    test_member_id INTEGER;
    test_product_id INTEGER;
BEGIN
    SELECT o.member_id, i.product_id
    INTO test_member_id, test_product_id
    FROM sale_order o
    INNER JOIN sale_order_item i
        ON o.id = i.sale_order_id
    WHERE o.status = 'COMPLETED'
    LIMIT 1;

    IF test_member_id IS NULL THEN
        RAISE NOTICE 'SKIPPED: No completed order found.';
    ELSE
        CALL create_review(
            test_member_id,
            test_product_id,
            5,
            'Testing successful review creation.'
        );

        RAISE NOTICE 'TEST PASSED: Review created for completed order.';
    END IF;
END;
$$;


-- Verify successful insertion.

SELECT *
FROM reviews
ORDER BY review_id DESC;


-- =========================================================
-- 5. TEST create_review: MEMBER DID NOT PURCHASE PRODUCT
-- =========================================================

-- Automatically find a member/product combination
-- without any matching order.

DO $$
DECLARE
    test_member_id INTEGER;
    test_product_id INTEGER;
BEGIN
    SELECT m.id, p.id
    INTO test_member_id, test_product_id
    FROM member m
    CROSS JOIN product p
    WHERE NOT EXISTS (
        SELECT 1
        FROM sale_order o
        INNER JOIN sale_order_item i
            ON o.id = i.sale_order_id
        WHERE o.member_id = m.id
          AND i.product_id = p.id
    )
    LIMIT 1;

    IF test_member_id IS NULL THEN
        RAISE NOTICE 'SKIPPED: No unpurchased member/product combination found.';
    ELSE
        BEGIN
            CALL create_review(
                test_member_id,
                test_product_id,
                4,
                'This review should be rejected.'
            );

            RAISE EXCEPTION
                'TEST FAILED: Review was unexpectedly created.';

        EXCEPTION
            WHEN raise_exception THEN
                IF SQLERRM =
                    'This product has not been ordered by you/delivered to you before.'
                THEN
                    RAISE NOTICE
                        'TEST PASSED: Member without purchase was rejected.';
                ELSE
                    RAISE;
                END IF;
        END;
    END IF;
END;
$$;


-- =========================================================
-- 6. TEST create_review: ORDER NOT COMPLETED
-- =========================================================

-- Find a member/product combination with a non-completed
-- order and no completed order for that same product.

DO $$
DECLARE
    test_member_id INTEGER;
    test_product_id INTEGER;
BEGIN
    SELECT o.member_id, i.product_id
    INTO test_member_id, test_product_id
    FROM sale_order o
    INNER JOIN sale_order_item i
        ON o.id = i.sale_order_id
    WHERE o.status <> 'COMPLETED'
      AND NOT EXISTS (
          SELECT 1
          FROM sale_order completed_order
          INNER JOIN sale_order_item completed_item
              ON completed_order.id = completed_item.sale_order_id
          WHERE completed_order.member_id = o.member_id
            AND completed_item.product_id = i.product_id
            AND completed_order.status = 'COMPLETED'
      )
    LIMIT 1;

    IF test_member_id IS NULL THEN
        RAISE NOTICE
            'SKIPPED: No suitable incomplete-order test record found.';
    ELSE
        BEGIN
            CALL create_review(
                test_member_id,
                test_product_id,
                3,
                'This review should be rejected because the order is incomplete.'
            );

            RAISE EXCEPTION
                'TEST FAILED: Review was unexpectedly created.';

        EXCEPTION
            WHEN raise_exception THEN
                IF SQLERRM =
                    'This product has not been ordered by you/delivered to you before.'
                THEN
                    RAISE NOTICE
                        'TEST PASSED: Incomplete order was rejected.';
                ELSE
                    RAISE;
                END IF;
        END;
    END IF;
END;
$$;


-- =========================================================
-- 7. TEST update_review
-- =========================================================

-- Update Review ID 1.

CALL update_review(
    1,
    4,
    'Updated review: The product is good.'
);


SELECT *
FROM reviews
WHERE review_id = 1;


-- =========================================================
-- 8. TEST get_reviews FUNCTION
-- =========================================================

-- Retrieve all reviews.

SELECT *
FROM get_reviews();


-- Retrieve one specific review.

SELECT *
FROM get_reviews(1);


-- Retrieve non-existent review.

SELECT *
FROM get_reviews(9999);


-- =========================================================
-- 9. TEST create_comment
-- =========================================================

-- Create top-level comment.

CALL create_comment(
    1,
    2,
    'Testing a new top-level comment.',
    NULL
);


-- Create reply to Comment ID 1.

CALL create_comment(
    1,
    3,
    'Testing a reply to another comment.',
    1
);


SELECT *
FROM comments
ORDER BY comment_id;


-- =========================================================
-- 10. TEST get_comments FUNCTION
-- =========================================================

-- Retrieve comments for Review 1.

SELECT *
FROM get_comments(1);


-- Retrieve comments for Review 2.

SELECT *
FROM get_comments(2);


-- Check nested comment depth.

SELECT
    comment_id,
    parent_comment_id,
    comment_text,
    depth
FROM get_comments(1);


-- =========================================================
-- 11. TEST delete_comment
-- =========================================================

-- Delete Comment ID 1.

CALL delete_comment(1);


-- Check whether Comment ID 1 was deleted.

SELECT *
FROM comments
WHERE comment_id = 1;


-- Check whether its replies were deleted.

SELECT *
FROM comments
WHERE parent_comment_id = 1;


-- =========================================================
-- 12. TEST delete_review
-- =========================================================

-- Delete Review ID 1.

CALL delete_review(1);


-- Check whether Review ID 1 was deleted.

SELECT *
FROM reviews
WHERE review_id = 1;


-- Check whether all its comments were deleted.

SELECT *
FROM comments
WHERE review_id = 1;


-- =========================================================
-- 13. VERIFY FUNCTIONS AND PROCEDURES
-- =========================================================

SELECT
    routine_name,
    routine_type
FROM information_schema.routines
WHERE routine_schema = 'public'
AND routine_name IN (
    'create_review',
    'update_review',
    'delete_review',
    'get_reviews',
    'create_comment',
    'get_comments',
    'delete_comment'
)
ORDER BY routine_name;


-- =========================================================
-- 14. FINAL TABLE CHECK
-- =========================================================

SELECT *
FROM reviews
ORDER BY review_id;

SELECT *
FROM comments
ORDER BY comment_id;
