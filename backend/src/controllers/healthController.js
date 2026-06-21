exports.getHealth = (req, res) => {
  res.json({
    success: true,
    message: 'Room tro manager backend is running',
  });
};
