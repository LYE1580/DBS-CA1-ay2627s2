const { EMPTY_RESULT_ERROR, UNIQUE_VIOLATION_ERROR, DUPLICATE_TABLE_ERROR } = require('../errors');
const reviewModel = require("../models/reviewModel");

module.exports.createReview = function (req,res) {
    const memberId = req.user.id
    const productId = req.params.productId
    const rating  = req.body.rating
    const reviewText = req.body.reviewText
    console.log(memberId,productId,rating,reviewText)

    return reviewModel
        .createReview(memberId,productId,rating,reviewText)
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

module.exports.updateReview = function (req,res) {
    const reviewId = req.params.reviewId
    const productId = req.body.productId
    const rating  = req.body.rating
    const reviewText = req.body.reviewText

    return reviewModel
        .updateReview(reviewId,productId,rating,reviewText)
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

module.exports.deleteReview = function (req,res) {
    const memberId = req.user.id
    const reviewId = req.params.reviewId

    return reviewModel
        .deleteReview(memberId,reviewId)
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

module.exports.getReviews = function (req, res) {
    const memberId = req.user.id

    return reviewModel
        .getReviews(memberId)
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