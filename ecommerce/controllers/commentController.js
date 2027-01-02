const { EMPTY_RESULT_ERROR, UNIQUE_VIOLATION_ERROR, DUPLICATE_TABLE_ERROR } = require('../errors');
const commentModel = require("../models/commentModel");

module.exports.createComment = function (req, res) {
    const reviewId = req.params.reviewId
    const memberId = req.user.id
    const commentText = req.body.commentText
    const parentCommentId = req.body.parentCommentId

    return commentModel
        .createComment(reviewId,memberId,commentText,parentCommentId)
        .then(function () {
            return res.status(201).json({"message":"Comment created successfully"});
        })
        .catch(function (error) {
            if (typeof error.statusCode === 'number') {
                return res.status(error.statusCode).json({ message: error.message });
            }
            console.error(error);
            return res.status(500).json({ message: 'Internal server error' });
        });  
}

module.exports.getComments = function (req, res) {
    const reviewId = req.params.reviewId

    return commentModel
        .getComments(reviewId)
        .then(function (comments) {
            return res.status(200).json({"comments":comments});
        })
        .catch(function (error) {
            if (typeof error.statusCode === 'number') {
                return res.status(error.statusCode).json({ message: error.message });
            }
            console.error(error);
            return res.status(500).json({ message: 'Internal server error' });
        }); 
}

module.exports.deleteComment = function (req,res) {
    const reviewId = req.params.commentId
    const memberId = req.user.id

    return commentModel
        .deleteComment(reviewId,memberId)
        .then(function () {
            return res.status(200).json({"message":"Comment deleted successfully"});
        })
        .catch(function (error) {
            if (typeof error.statusCode === 'number') {
                return res.status(error.statusCode).json({ message: error.message });
            }
            console.error(error);
            return res.status(500).json({ message: 'Internal server error' });
        }); 
}