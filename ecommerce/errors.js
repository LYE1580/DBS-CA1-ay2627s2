/* eslint-disable max-classes-per-file */

class AppError extends Error {
    constructor(message, statusCode = 500) {
        super(message);
        this.name = this.constructor.name;
        this.statusCode = statusCode;
    }
}

module.exports.DUPLICATE_TABLE_ERROR = class DUPLICATE_TABLE_ERROR extends AppError {
    constructor(tableName) {
        super(`Table ${tableName} already exists!`, 409);
    }
};

module.exports.UNDEFINED_TABLE_ERROR = class UNDEFINED_TABLE_ERROR extends AppError {
    constructor(tableName) {
        super(`Table ${tableName} does not exist!`, 500);
    }
};

module.exports.EMPTY_RESULT_ERROR = class EMPTY_RESULT_ERROR extends AppError {
    constructor(message = 'No matching record found') {
        super(message, 404);
    }
};

module.exports.UNIQUE_VIOLATION_ERROR = class UNIQUE_VIOLATION_ERROR extends AppError {
    constructor(message = 'Duplicate record violates unique constraint') {
        super(message, 409);
    }
};

module.exports.FOREIGN_KEY_VIOLATION_ERROR = class FOREIGN_KEY_VIOLATION_ERROR extends AppError {
    constructor(message = 'Referenced record does not exist or is in use') {
        super(message, 400);
    }
};

module.exports.NOT_NULL_VIOLATION_ERROR = class NOT_NULL_VIOLATION_ERROR extends AppError {
    constructor(message = 'Required field cannot be null') {
        super(message, 400);
    }
};

module.exports.CHECK_VIOLATION_ERROR = class CHECK_VIOLATION_ERROR extends AppError {
    constructor(message = 'Value fails check constraint') {
        super(message, 400);
    }
};

module.exports.INVALID_TEXT_REPRESENTATION_ERROR = class INVALID_TEXT_REPRESENTATION_ERROR extends AppError {
    constructor(message = 'Invalid input syntax') {
        super(message, 400);
    }
};

module.exports.INSUFFICIENT_PRIVILEGE_ERROR = class INSUFFICIENT_PRIVILEGE_ERROR extends AppError {
    constructor(message = 'Forbidden: insufficient privileges') {
        super(message, 403);
    }
};

module.exports.RAISE_EXCEPTION = class RAISE_EXCEPTION extends AppError {
    constructor(message = 'Database exception raised', statusCode = 400) {
        super(message, statusCode);
    }
};

// See more: https://www.postgresql.org/docs/current/errcodes-appendix.html
module.exports.SQL_ERROR_CODE = {
    // Class 02 - No Data
    NO_DATA: '02000',

    // Class 22 - Data Exception
    INVALID_TEXT_REPRESENTATION: '22P02',
    NUMERIC_VALUE_OUT_OF_RANGE: '22003',
    INVALID_DATETIME_FORMAT: '22007',

    // Class 23 - Integrity Constraint Violation
    INTEGRITY_CONSTRAINT_VIOLATION: '23000',
    RESTRICT_VIOLATION: '23001',
    NOT_NULL_VIOLATION: '23502',
    FOREIGN_KEY_VIOLATION: '23503',
    UNIQUE_VIOLATION: '23505',
    CHECK_VIOLATION: '23514',

    // Class 42 - Syntax Error or Access Rule Violation
    INSUFFICIENT_PRIVILEGE: '42501',
    UNDEFINED_TABLE: '42P01',
    DUPLICATE_TABLE: '42P07',

    // Class P0 - PL/pgSQL Error
    PLPGSQL_ERROR: 'P0000',
    RAISE_EXCEPTION: 'P0001',
    NO_DATA_FOUND: 'P0002',
    TOO_MANY_ROWS: 'P0003',
    ASSERT_FAILURE: 'P0004',
};
