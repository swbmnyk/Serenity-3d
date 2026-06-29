const mongoose = require("mongoose");

const notificationSchema = new mongoose.Schema(
  {

    recipientEmail: {
      type: String,
      required: true,
      index: true,
    },

    senderUsername: {
      type: String,
      required: true,
    },

    type: {
      type: String,
      required: true,
    },

    postId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Discussion",
      required: true,
    },
    postTitle: {
      type: String,
      required: true,
    },

    snippet: {
      type: String,
      default: "",
    },
    read: {
      type: Boolean,
      default: false,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model("Notification", notificationSchema);
