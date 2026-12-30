const express = require("express");
const router = express.Router();
const comentController = require("../controllers/commentController");
const { verifyToken } = require("../middleware/auth");

module.exports = router;