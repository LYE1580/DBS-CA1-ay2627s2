const express = require("express");
const router = express.Router();
const commentController = require("../controllers/commentController");
const { verifyToken } = require("../middleware/auth");


router.post('/:reviewId',verifyToken,commentController.createComment);
router.get('/:reviewId',verifyToken,commentController.getComments)
router.delete('/:commentId', verifyToken, commentController.deleteComment);

module.exports = router;