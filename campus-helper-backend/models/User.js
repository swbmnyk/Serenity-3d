const mongoose = require("mongoose");

const userSchema = new mongoose.Schema({
  name: {
    type: String,
    required: true,
  },
  hall: {
    type: String,
    required: true,
  },
  email: {
    type: String,
    required: true,
    unique: true,
  },
  password: {
    type: String,
    required: true,
  },
  verified: {
    type: Boolean,
    default: false,
  },

  username: {
    type: String,
    unique: true,
    sparse: true,       
  },

  usernameConfirmed: {
    type: Boolean,
    default: false,
  },
  phone: {
    type: String,
    default: '',
  },
});

module.exports = mongoose.model("User", userSchema);