
BEGIN;

DO $$
DECLARE
    v_member1 INTEGER;
    v_member2 INTEGER;
    v_product1 INTEGER;
    v_product2 INTEGER;

    v_review1 INTEGER;
    v_review2 INTEGER;
    v_review_delete INTEGER;

    v_comment1 INTEGER;
    v_comment2 INTEGER;
    v_comment3 INTEGER;
    v_comment4 INTEGER;

    v_count INTEGER;
    v_depth INTEGER;
    v_rejected BOOLEAN;

    v_invalid_member INTEGER;
    v_invalid_product INTEGER;
BEGIN

    RAISE NOTICE '=====================================';
    RAISE NOTICE 'PHASE 4: REVIEW PROCEDURE/FUNCTION TESTS';
    RAISE NOTICE '=====================================';

    -- Find two existing members.
    SELECT id INTO v_member1
    FROM member
    ORDER BY id
    LIMIT 1;

    SELECT id INTO v_member2
    FROM member
    WHERE id <> v_member1
    ORDER BY id
    LIMIT 1;

    -- Find an eligible completed-order purchase.
    SELECT o.member_id, i.product_id
    INTO v_member1, v_product1
    FROM sale_order o
    INNER JOIN sale_order_item i
        ON i.sale_order_id = o.id
    WHERE o.status = 'COMPLETED'
    LIMIT 1;

    -- Find a second member.
    SELECT id INTO v_member2
    FROM member
    WHERE id <> v_member1
    ORDER BY id
    LIMIT 1;

    IF v_member1 IS NULL OR v_member2 IS NULL
       OR v_product1 IS NULL THEN
        RAISE EXCEPTION
            'TEST SETUP FAILED: Need two members and one completed-order purchase.';
    END IF;

    RAISE NOTICE 'Test members: %, %', v_member1, v_member2;
    RAISE NOTICE 'Test product: %', v_product1;


    --------------------------------------------------
    -- TEST 1: CREATE REVIEW SUCCESS
    --------------------------------------------------

    CALL create_review(
        v_member1,
        v_product1,
        5,
        'Test review created successfully'
    );

    SELECT review_id INTO v_review1
    FROM reviews
    WHERE member_id = v_member1
      AND product_id = v_product1
      AND review_text = 'Test review created successfully'
    ORDER BY review_id DESC
    LIMIT 1;

    IF v_review1 IS NULL THEN
        RAISE EXCEPTION 'TEST FAILED: create_review did not create a review.';
    END IF;

    RAISE NOTICE 'PASS: Eligible member can create a review.';


    --------------------------------------------------
    -- TEST 2: CREATE REVIEW INVALID PURCHASE
    --------------------------------------------------

    -- Find a member/product combination without a
    -- completed order for that product.
    SELECT m.id, p.id
    INTO v_invalid_member, v_invalid_product
    FROM member m
    CROSS JOIN product p
    WHERE NOT EXISTS (
        SELECT 1
        FROM sale_order o
        INNER JOIN sale_order_item i
            ON i.sale_order_id = o.id
        WHERE o.member_id = m.id
          AND i.product_id = p.id
          AND o.status = 'COMPLETED'
    )
    LIMIT 1;

    IF v_invalid_member IS NOT NULL
       AND v_invalid_product IS NOT NULL THEN

        v_rejected := FALSE;

        BEGIN
            CALL create_review(
                v_invalid_member,
                v_invalid_product,
                4,
                'This review should not be created'
            );
        EXCEPTION
            WHEN OTHERS THEN
                v_rejected := TRUE;
        END;

        IF NOT v_rejected THEN
            RAISE EXCEPTION
                'TEST FAILED: create_review accepted a member without a completed purchase.';
        END IF;

        RAISE NOTICE 'PASS: Review creation rejected without completed purchase.';
    ELSE
        RAISE NOTICE
            'SKIPPED: No member/product combination without a completed purchase was found.';
    END IF;


    --------------------------------------------------
    -- TEST 3: UPDATE REVIEW SUCCESS
    --------------------------------------------------

    CALL update_review(
        v_review1,
        4,
        v_member1,
        'Updated test review'
    );

    SELECT COUNT(*) INTO v_count
    FROM reviews
    WHERE review_id = v_review1
      AND rating = 4
      AND review_text = 'Updated test review';

    IF v_count <> 1 THEN
        RAISE EXCEPTION 'TEST FAILED: Review was not updated correctly.';
    END IF;

    RAISE NOTICE 'PASS: Review owner can update their review.';


    --------------------------------------------------
    -- TEST 4: UPDATE REVIEW OWNERSHIP
    --------------------------------------------------

    v_rejected := FALSE;

    BEGIN
        CALL update_review(
            v_review1,
            3,
            v_member2,
            'Unauthorized update'
        );
    EXCEPTION
        WHEN OTHERS THEN
            v_rejected := TRUE;
    END;

    IF NOT v_rejected THEN
        RAISE EXCEPTION
            'TEST FAILED: Another member was able to update the review.';
    END IF;

    RAISE NOTICE 'PASS: Another member cannot update the review.';


    --------------------------------------------------
    -- TEST 5: GET ALL REVIEWS
    --------------------------------------------------

    SELECT COUNT(*) INTO v_count
    FROM get_reviews();

    IF v_count < 1 THEN
        RAISE EXCEPTION 'TEST FAILED: get_reviews() returned no reviews.';
    END IF;

    RAISE NOTICE 'PASS: get_reviews() retrieves reviews.';


    --------------------------------------------------
    -- TEST 6: GET ONE SPECIFIC REVIEW
    --------------------------------------------------

    SELECT COUNT(*) INTO v_count
    FROM get_reviews(v_review1);

    IF v_count <> 1 THEN
        RAISE EXCEPTION
            'TEST FAILED: get_reviews(review_id) did not return exactly one review.';
    END IF;

    RAISE NOTICE 'PASS: get_reviews(review_id) retrieves one review.';


    --------------------------------------------------
    -- TEST 7: DELETE REVIEW OWNERSHIP
    --------------------------------------------------

    v_rejected := FALSE;

    BEGIN
        CALL delete_review(v_review1, v_member2);
    EXCEPTION
        WHEN OTHERS THEN
            v_rejected := TRUE;
    END;

    IF NOT v_rejected THEN
        RAISE EXCEPTION
            'TEST FAILED: Another member was able to delete the review.';
    END IF;

    RAISE NOTICE 'PASS: Another member cannot delete the review.';


    --------------------------------------------------
    -- TEST 8: DELETE REVIEW SUCCESS
    --------------------------------------------------

    CALL delete_review(v_review1, v_member1);

    SELECT COUNT(*) INTO v_count
    FROM reviews
    WHERE review_id = v_review1;

    IF v_count <> 0 THEN
        RAISE EXCEPTION 'TEST FAILED: Review was not deleted.';
    END IF;

    RAISE NOTICE 'PASS: Review owner can delete their review.';


    RAISE NOTICE '=====================================';
    RAISE NOTICE 'PHASE 5: COMMENT PROCEDURE/FUNCTION TESTS';
    RAISE NOTICE '=====================================';


    --------------------------------------------------
    -- COMMENT TEST SETUP
    --------------------------------------------------

    -- Re-create a review for comment tests.
    CALL create_review(
        v_member1,
        v_product1,
        5,
        'Review for comment tests'
    );

    SELECT review_id INTO v_review1
    FROM reviews
    WHERE member_id = v_member1
      AND product_id = v_product1
      AND review_text = 'Review for comment tests'
    ORDER BY review_id DESC
    LIMIT 1;

    -- Create another review owned by member 2.
    -- Use a product member 2 has purchased in a
    -- completed order.
    SELECT i.product_id
    INTO v_product2
    FROM sale_order o
    INNER JOIN sale_order_item i
        ON i.sale_order_id = o.id
    WHERE o.member_id = v_member2
      AND o.status = 'COMPLETED'
    LIMIT 1;

    IF v_product2 IS NOT NULL THEN
        CALL create_review(
            v_member2,
            v_product2,
            4,
            'Second review for comment tests'
        );

        SELECT review_id INTO v_review2
        FROM reviews
        WHERE member_id = v_member2
          AND product_id = v_product2
          AND review_text = 'Second review for comment tests'
        ORDER BY review_id DESC
        LIMIT 1;
    ELSE
        RAISE NOTICE
            'SKIPPED cross-review test: second member has no completed purchase.';
    END IF;


    --------------------------------------------------
    -- TEST 9: TOP-LEVEL COMMENT BY ANOTHER MEMBER
    --------------------------------------------------

    CALL create_comment(
        v_review1,
        v_member2,
        'Top-level comment by another member'
    );

    SELECT comment_id INTO v_comment1
    FROM comments
    WHERE review_id = v_review1
      AND member_id = v_member2
      AND comment_text = 'Top-level comment by another member'
    ORDER BY comment_id DESC
    LIMIT 1;

    IF v_comment1 IS NULL THEN
        RAISE EXCEPTION
            'TEST FAILED: Another member could not comment on the review.';
    END IF;

    RAISE NOTICE 'PASS: Another member can create a top-level comment.';


    --------------------------------------------------
    -- TEST 10: REVIEW AUTHOR CANNOT TOP-LEVEL COMMENT
    --------------------------------------------------

    v_rejected := FALSE;

    BEGIN
        CALL create_comment(
            v_review1,
            v_member1,
            'This top-level comment should be rejected'
        );
    EXCEPTION
        WHEN OTHERS THEN
            v_rejected := TRUE;
    END;

    IF NOT v_rejected THEN
        RAISE EXCEPTION
            'TEST FAILED: Review author created a top-level comment.';
    END IF;

    RAISE NOTICE 'PASS: Review author cannot top-level comment on own review.';


    --------------------------------------------------
    -- TEST 11: REVIEW AUTHOR CAN REPLY TO ANOTHER MEMBER
    --------------------------------------------------

    CALL create_comment(
        v_review1,
        v_member1,
        'Reply by review author',
        v_comment1
    );

    SELECT comment_id INTO v_comment2
    FROM comments
    WHERE review_id = v_review1
      AND member_id = v_member1
      AND parent_comment_id = v_comment1
    ORDER BY comment_id DESC
    LIMIT 1;

    IF v_comment2 IS NULL THEN
        RAISE EXCEPTION
            'TEST FAILED: Review author could not reply to another member.';
    END IF;

    RAISE NOTICE 'PASS: Review author can reply to another member comment.';


    --------------------------------------------------
    -- TEST 12: REVIEW AUTHOR CANNOT REPLY TO OWN COMMENT
    --------------------------------------------------

    v_rejected := FALSE;

    BEGIN
        CALL create_comment(
            v_review1,
            v_member1,
            'This reply should be rejected',
            v_comment2
        );
    EXCEPTION
        WHEN OTHERS THEN
            v_rejected := TRUE;
    END;

    IF NOT v_rejected THEN
        RAISE EXCEPTION
            'TEST FAILED: Review author replied to their own comment.';
    END IF;

    RAISE NOTICE 'PASS: Review author cannot reply to own comment.';


    --------------------------------------------------
    -- TEST 13: ANOTHER MEMBER CAN REPLY
    --------------------------------------------------

    CALL create_comment(
        v_review1,
        v_member2,
        'Nested reply by another member',
        v_comment2
    );

    SELECT comment_id INTO v_comment3
    FROM comments
    WHERE review_id = v_review1
      AND member_id = v_member2
      AND parent_comment_id = v_comment2
    ORDER BY comment_id DESC
    LIMIT 1;

    IF v_comment3 IS NULL THEN
        RAISE EXCEPTION
            'TEST FAILED: Another member could not create a nested reply.';
    END IF;

    RAISE NOTICE 'PASS: Another member can create a nested reply.';


    --------------------------------------------------
    -- TEST 14: REPLY TO COMMENT UNDER ANOTHER REVIEW
    --------------------------------------------------

    IF v_review2 IS NOT NULL THEN

        -- Create a comment under the second review.
        CALL create_comment(
            v_review2,
            v_member1,
            'Comment under second review'
        );

        SELECT comment_id INTO v_comment4
        FROM comments
        WHERE review_id = v_review2
          AND member_id = v_member1
          AND comment_text = 'Comment under second review'
        ORDER BY comment_id DESC
        LIMIT 1;

        v_rejected := FALSE;

        BEGIN
            CALL create_comment(
                v_review1,
                v_member2,
                'Cross-review reply should be rejected',
                v_comment4
            );
        EXCEPTION
            WHEN OTHERS THEN
                v_rejected := TRUE;
        END;

        IF NOT v_rejected THEN
            RAISE EXCEPTION
                'TEST FAILED: Reply was accepted under the wrong review.';
        END IF;

        RAISE NOTICE 'PASS: Cross-review replies are rejected.';
    END IF;


    --------------------------------------------------
    -- TEST 15: GET COMMENTS AND CHECK DEPTH
    --------------------------------------------------

    SELECT COUNT(*) INTO v_count
    FROM get_comments(v_review1);

    IF v_count < 3 THEN
        RAISE EXCEPTION
            'TEST FAILED: get_comments() did not retrieve the comment hierarchy.';
    END IF;

    SELECT depth INTO v_depth
    FROM get_comments(v_review1)
    WHERE comment_id = v_comment3;

    IF v_depth <> 2 THEN
        RAISE EXCEPTION
            'TEST FAILED: Nested comment depth was incorrect.';
    END IF;

    RAISE NOTICE 'PASS: get_comments() retrieves nested comments and correct depth.';


    --------------------------------------------------
    -- TEST 16: DELETE COMMENT OWNERSHIP
    --------------------------------------------------

    v_rejected := FALSE;

    BEGIN
        CALL delete_comment(v_comment1, v_member1);
    EXCEPTION
        WHEN OTHERS THEN
            v_rejected := TRUE;
    END;

    IF NOT v_rejected THEN
        RAISE EXCEPTION
            'TEST FAILED: Another member deleted a comment they do not own.';
    END IF;

    RAISE NOTICE 'PASS: Members cannot delete another member comments.';


    --------------------------------------------------
    -- TEST 17: DELETE COMMENT AND CASCADE REPLIES
    --------------------------------------------------

    -- v_member2 owns v_comment1, which has replies.
    CALL delete_comment(v_comment1, v_member2);

    SELECT COUNT(*) INTO v_count
    FROM comments
    WHERE comment_id IN (v_comment1, v_comment2, v_comment3);

    IF v_count <> 0 THEN
        RAISE EXCEPTION
            'TEST FAILED: Deleting a parent comment did not delete all replies.';
    END IF;

    RAISE NOTICE 'PASS: Deleting a parent comment deletes nested replies.';


    --------------------------------------------------
    -- TEST 18: DELETE REVIEW AND CASCADE COMMENTS
    --------------------------------------------------

    -- Create another comment under the second review
    -- if the second review exists.
    IF v_review2 IS NOT NULL THEN

        CALL create_comment(
            v_review2,
            v_member1,
            'Comment for review deletion test'
        );

        CALL delete_review(v_review2, v_member2);

        SELECT COUNT(*) INTO v_count
        FROM comments
        WHERE review_id = v_review2;

        IF v_count <> 0 THEN
            RAISE EXCEPTION
                'TEST FAILED: Deleting review did not cascade to comments.';
        END IF;

        RAISE NOTICE 'PASS: Deleting a review deletes its comments.';
    END IF;


    RAISE NOTICE '=====================================';
    RAISE NOTICE 'ALL AVAILABLE TESTS COMPLETED';
    RAISE NOTICE '=====================================';

END;
$$;

-- Undo all test records and changes.
ROLLBACK;
