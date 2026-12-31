const express = require("express");
const router = express.Router();
const reviewController = require("../controllers/reviewController");
const { verifyToken } = require("../middleware/auth");

router.post('/:productId',verifyToken,reviewController.createReview)
router.get('/',verifyToken,reviewController.retrieveReviewByMemberId)
router.put('/:reviewId',verifyToken,reviewController.updateReview)
router.delete('/:reviewId',verifyToken,reviewController.deleteReview)

module.exports = router;