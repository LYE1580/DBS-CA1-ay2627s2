const {
    EMPTY_RESULT_ERROR,
    UNIQUE_VIOLATION_ERROR,
    DUPLICATE_TABLE_ERROR,
    UNDEFINED_TABLE_ERROR,
    FOREIGN_KEY_VIOLATION_ERROR,
    NOT_NULL_VIOLATION_ERROR,
    CHECK_VIOLATION_ERROR,
    INVALID_TEXT_REPRESENTATION_ERROR,
    INSUFFICIENT_PRIVILEGE_ERROR,
    RAISE_EXCEPTION,
    SQL_ERROR_CODE,
} = require('../errors');

const reviewModel = require("../models/reviewModel");

module.exports.createReview = function (req,res) {
    const memberId = req.user.id
    const productId = req.params.productId
    const rating  = req.body.rating
    const reviewText = req.body.reviewText

    if(
        rating == undefined ||
        productId === undefined
    ){
        return res.status(401).json({"message":"productId or rating missing"})
    };
    if(rating>5 || rating<1){
        return res.status(400).json({"message":"Rating must be between 1 and 5 inclusive"})
    };

    return reviewModel
        .createReview(memberId,productId,rating,reviewText)
        .then(function () {
            return res.status(201).json({"message":"Review created successfully"});
        })
        .catch(function (error) {
            if (typeof error.statusCode === 'number') {
                return res.status(error.statusCode).json({ message: error.message });
            }
            console.error(error);
            return res.status(500).json({ message: 'Internal server error' });
        });   
}

module.exports.updateReview = function (req,res) {
    const reviewId = req.params.reviewId
    const memberId = req.user.id
    const rating  = req.body.rating
    const reviewText = req.body.reviewText

    if(
        rating == undefined ||
        reviewId === undefined
    ){
        return res.status(400).json({"message":"productId or rating missing"})
    };
    if(rating>5 || rating<1){
        return res.status(400).json({"message":"Rating must be between 1 and 5 inclusive"})
    };

    return reviewModel
        .updateReview(reviewId,rating,memberId,reviewText)
        .then(function () {
            return res.status(200).json({"message":"Review updated successfully"});
        })
        .catch(function (error) {
            if (typeof error.statusCode === 'number') {
                return res.status(error.statusCode).json({ message: error.message });
            }
            console.error(error);
            return res.status(500).json({ message: 'Internal server error' });
        });     
}

module.exports.deleteReview = function (req,res) {
    const memberId = req.user.id
    const reviewId = req.params.reviewId

    return reviewModel
        .deleteReview(memberId,reviewId)
        .then(function () {
            return res.status(200).json({"message":"Review deleted successfully"});
        })
        .catch(function (error) {
            if (typeof error.statusCode === 'number') {
                return res.status(error.statusCode).json({ message: error.message });
            }
            console.error(error);
            return res.status(500).json({ message: 'Internal server error' });
        });   
}

module.exports.getReviews = function (req, res) {
    const memberId = req.user.id

    return reviewModel
        .getReviews(memberId)
        .then(function (reviews) {
            return res.status(200).json({"reviews":reviews});
        })
        .catch(function (error) {
            if (typeof error.statusCode === 'number') {
                return res.status(error.statusCode).json({ message: error.message });
            }
            console.error(error);
            return res.status(500).json({ message: 'Internal server error' });
        });   
}