const express = require('express');
const cors = require('cors');
require('dotenv').config();

const routes = require('./routes');
const errorHandler = require('./middlewares/errorHandler');
const { testConnection } = require('./config/db');

const app = express();

app.use(cors({
  origin: function(origin, callback) {
    if (!origin || origin.match(/^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/)) {
      callback(null, true);
    } else {
      callback(new Error('Not allowed by CORS'));
    }
  },
  credentials: true,
}));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(routes);
app.use(errorHandler);

const port = process.env.PORT || 5000;

if (require.main === module) {
  (async () => {
    try {
      await testConnection();
      app.listen(port, () => {
        console.log(`Server is running on port ${port}`);
      });
    } catch (error) {
      console.error('Failed to connect to MySQL:', error.message);
      process.exit(1);
    }
  })();
}

module.exports = app;
