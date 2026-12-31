const { query } = require("../config/database");
const { EMPTY_RESULT_ERROR, SQL_ERROR_CODE, UNIQUE_VIOLATION_ERROR } = require('../errors');

module.exports.createComment = function createComment(reviewId,memberId,commentText,parentCommentId) {
return query('CALL create_comment($1, $2, $3, $4)', [reviewId,memberId,commentText,parentCommentId])
.then(function (result) {
console.log('Comment created successfully');
})
.catch(function (error) {
throw error;
});
};

module.exports.getComments = function getComments(reviewId) {
return query('SELECT * FROM get_comments($1) AS result',[reviewId])
.then(function (result) {
const rows = result.rows;
return rows;
})
.catch(function (error) {
throw error;
});
};

module.exports.deleteComment = function deleteComment(commentId,memberId) {
return query('CALL delete_comment($1, $2)', [commentId,memberId])
.then(function (result) {
console.log('Comment deleted successfully');
})
.catch(function (error) {
throw error;
});
};