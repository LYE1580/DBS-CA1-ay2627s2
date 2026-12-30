
BEGIN;

DO $$
DECLARE
    v_member1 INTEGER;
    v_member2 INTEGER;
    v_product1 INTEGER;
    v_product2 INTEGER;

    v_review1 INTEGER;
    v_review2 INTEGER;

    v_comment1 INTEGER;
    v_comment2 INTEGER;

    v_rejected BOOLEAN;
    v_count INTEGER;
BEGIN

    -- Find two different members with completed purchases.
    SELECT o.member_id, i.product_id
    INTO v_member1, v_product1
    FROM sale_order o
    INNER JOIN sale_order_item i
        ON i.sale_order_id = o.id
    WHERE o.status = 'COMPLETED'
    ORDER BY o.member_id
    LIMIT 1;

    SELECT o.member_id, i.product_id
    INTO v_member2, v_product2
    FROM sale_order o
    INNER JOIN sale_order_item i
        ON i.sale_order_id = o.id
    WHERE o.status = 'COMPLETED'
      AND o.member_id <> v_member1
    ORDER BY o.member_id
    LIMIT 1;

    IF v_member1 IS NULL OR v_member2 IS NULL THEN
        RAISE EXCEPTION
            'TEST SETUP FAILED: Two different members with completed purchases are required.';
    END IF;

    RAISE NOTICE 'Test member 1: %, product: %', v_member1, v_product1;
    RAISE NOTICE 'Test member 2: %, product: %', v_member2, v_product2;


    -----------------------------------------------
    -- CREATE TWO REVIEWS
    -----------------------------------------------

    CALL create_review(
        v_member1,
        v_product1,
        5,
        'Cross-review test review 1'
    );

    SELECT review_id INTO v_review1
    FROM reviews
    WHERE member_id = v_member1
      AND product_id = v_product1
      AND review_text = 'Cross-review test review 1'
    ORDER BY review_id DESC
    LIMIT 1;


    CALL create_review(
        v_member2,
        v_product2,
        4,
        'Cross-review test review 2'
    );

    SELECT review_id INTO v_review2
    FROM reviews
    WHERE member_id = v_member2
      AND product_id = v_product2
      AND review_text = 'Cross-review test review 2'
    ORDER BY review_id DESC
    LIMIT 1;


    -----------------------------------------------
    -- TEST 1: CREATE COMMENT UNDER REVIEW 2
    -----------------------------------------------

    -- Member 1 is not the author of review 2.
    CALL create_comment(
        v_review2,
        v_member1,
        'Comment belonging to review 2'
    );

    SELECT comment_id INTO v_comment1
    FROM comments
    WHERE review_id = v_review2
      AND member_id = v_member1
      AND comment_text = 'Comment belonging to review 2'
    ORDER BY comment_id DESC
    LIMIT 1;

    IF v_comment1 IS NULL THEN
        RAISE EXCEPTION
            'TEST FAILED: Could not create comment under review 2.';
    END IF;

    RAISE NOTICE 'PASS: Comment created under review 2.';


    -----------------------------------------------
    -- TEST 2: REJECT CROSS-REVIEW REPLY
    -----------------------------------------------

    -- Member 2 tries to reply under review 1
    -- using a parent comment belonging to review 2.

    v_rejected := FALSE;

    BEGIN
        CALL create_comment(
            v_review1,
            v_member2,
            'This cross-review reply should be rejected',
            v_comment1
        );
    EXCEPTION
        WHEN OTHERS THEN
            v_rejected := TRUE;
    END;

    IF NOT v_rejected THEN
        RAISE EXCEPTION
            'TEST FAILED: Cross-review reply was accepted.';
    END IF;

    RAISE NOTICE 'PASS: Cross-review reply was rejected.';


    -----------------------------------------------
    -- TEST 3: CREATE COMMENT FOR REVIEW DELETION
    -----------------------------------------------

    CALL create_comment(
        v_review1,
        v_member2,
        'Comment for review deletion test'
    );

    SELECT comment_id INTO v_comment2
    FROM comments
    WHERE review_id = v_review1
      AND member_id = v_member2
      AND comment_text = 'Comment for review deletion test'
    ORDER BY comment_id DESC
    LIMIT 1;

    IF v_comment2 IS NULL THEN
        RAISE EXCEPTION
            'TEST FAILED: Could not create comment for deletion test.';
    END IF;

    RAISE NOTICE 'PASS: Comment created for review deletion test.';


    -----------------------------------------------
    -- TEST 4: DELETE REVIEW AND CHECK CASCADE
    -----------------------------------------------

    CALL delete_review(v_review1, v_member1);

    SELECT COUNT(*) INTO v_count
    FROM comments
    WHERE review_id = v_review1;

    IF v_count <> 0 THEN
        RAISE EXCEPTION
            'TEST FAILED: Comments were not deleted with their review.';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM reviews
    WHERE review_id = v_review1;

    IF v_count <> 0 THEN
        RAISE EXCEPTION
            'TEST FAILED: Review was not deleted.';
    END IF;

    RAISE NOTICE 'PASS: Deleting a review also deletes its comments.';


    RAISE NOTICE '=====================================';
    RAISE NOTICE 'ADDITIONAL PHASE 5 TESTS COMPLETED';
    RAISE NOTICE '=====================================';

END;
$$;

ROLLBACK;
