const { query } = require("../config/database");

module.exports.createReview = function createReview(memberId,productId,rating,reviewText){
    return query('CALL create_review($1, $2, $3, $4)', [memberId,productId,rating,reviewText])
    .then(function (result) {
    console.log('Review created successfully');
    })
    .catch(function (error) {
    throw error;
    });
}

module.exports.updateReview = function updateReview(memberId,productId,rating,reviewText) {
    return query('CALL update_review($1, $2, $3, $4)', [memberId,productId,rating,reviewText])
    .then(function (result) {
    console.log('Review updated successfully');
    })
    .catch(function (error) {
    throw error;
    });
};

module.exports.deleteReview = function deleteReview(memberId,reviewId) {
    return query('CALL delete_review($1, $2, $3, $4)', [memberId,reviewId])
    .then(function (result) {
    console.log('Review deleted successfully');
    })
    .catch(function (error) {
    throw error;
    });
};

module.exports.getReviews = function getReviews(memberId) {
return query('SELECT * FROM get_reviews($1) AS result',[memberId])
.then(function (result) {
const rows = result.rows;
return rows;
})
.catch(function (error) {
throw error;
});
};