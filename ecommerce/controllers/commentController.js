const { EMPTY_RESULT_ERROR, UNIQUE_VIOLATION_ERROR, DUPLICATE_TABLE_ERROR } = require('../errors');
const commentModel = require("../models/commentModel");

module.exports.createComment = function (req, res) {
    const reviewId = req.param.reviewId
    const memberId = req.body.memberId
    const commentText = req.body.commentText
    const parentCommentId = req.body.parentCommentId

    return commentModel
        .createComment(reviewId,memberId,commentText,parentCommentId)
        .then(function () {
            return res.sendStatus(201);
        })
        .catch(function (error) {
            console.error(error);
            if (error instanceof UNIQUE_VIOLATION_ERROR) {
                return res.status(400).json({ error: error.message });
            }
            return res.status(500).json({ error: error.message });
        });
}

module.exports.getComments = function (req, res) {
    const reviewId = req.param.reviewId

    return commentModel
        .getComments(reviewId)
        .then(function () {
            return res.sendStatus(201);
        })
        .catch(function (error) {
            console.error(error);
            if(error instanceof EMPTY_RESULT_ERROR) {
                return res.status(404).json({ error: error.message});
            }
            return res.status(500).json({ error: error.message })
        })
}

module.exports.deleteComments = function (req,res) {
    const reviewId = req.param.commentId
    const memberId = req.body.memberId

    return commentModel
        .deleteComment(reviewId,memberId)
        .then(function () {
            return res.sendStatus(201);
        })
        .catch(function (error) {
            console.error(error);
            if(error instanceof EMPTY_RESULT_ERROR) {
                return res.status(404).json({ error: error.message});
            }
            return res.status(500).json({ error: error.message })
        })
}