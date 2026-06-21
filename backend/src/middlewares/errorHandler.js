const isSqlError = (error) => {
  return Boolean(error && (error.code || error.sqlMessage || error.sqlState || error.errno));
};

const logError = (error, req) => {
  const requestInfo = req ? `${req.method} ${req.originalUrl}` : 'unknown request';

  console.error('================ ERROR ================');
  console.error(`[${requestInfo}] ${error.message}`);

  if (isSqlError(error)) {
    console.error('SQL error details:', {
      code: error.code,
      errno: error.errno,
      sqlState: error.sqlState,
      sqlMessage: error.sqlMessage,
    });
  }

  if (error.stack) {
    console.error(error.stack);
  }

  console.error('=======================================');
};

module.exports = (err, req, res, next) => {
  logError(err, req);

  const statusCode = err.statusCode || 500;

  res.status(statusCode).json({
    message: err.message || 'Internal Server Error',
  });
};