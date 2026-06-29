const express = require("express");
const router = express.Router();
const Message = require("../models/Message");
const User = require("../models/User");

const checkUser = async (req, res, next) => {
  const { username } = req.query;
  if (!username) {
    return res.status(400).json({ error: "username query parameter is required" });
  }
  const user = await User.findOne({ username });
  if (!user) {
    return res.status(404).json({ error: "User not found" });
  }
  next();
};

router.get("/threads", checkUser, async (req, res) => {
  try {
    const { username } = req.query;

    const messages = await Message.find({
      $or: [{ senderUsername: username }, { receiverUsername: username }]
    }).sort({ createdAt: -1 });

    const threads = {};

    messages.forEach(msg => {

      const otherUsername = msg.senderUsername === username ? msg.receiverUsername : msg.senderUsername;

      if (!threads[otherUsername]) {
        threads[otherUsername] = {
          otherUsername,
          latestMessage: msg,
          unreadCount: (msg.receiverUsername === username && !msg.read) ? 1 : 0
        };
      } else if (msg.receiverUsername === username && !msg.read) {

        threads[otherUsername].unreadCount++;
      }
    });

    res.json(Object.values(threads));

  } catch (error) {
    console.error("GET /chat/threads ERROR:", error);
    res.status(500).json({ error: "Internal server error" });
  }
});

router.get("/unread-count", checkUser, async (req, res) => {
  try {
    const { username } = req.query;
    const count = await Message.countDocuments({
      receiverUsername: username,
      read: false
    });
    res.json({ unreadCount: count });
  } catch (error) {
    console.error("GET /chat/unread-count ERROR:", error);
    res.status(500).json({ error: "Internal server error" });
  }
});

router.get("/:otherUsername", checkUser, async (req, res) => {
  try {
    const { username } = req.query;
    const { otherUsername } = req.params;

    const otherUser = await User.findOne({ username: otherUsername });
    if (!otherUser) {

      return res.status(404).json({ error: "The user you are trying to message does not exist" });
    }

    const messages = await Message.find({
      $or: [
        { senderUsername: username, receiverUsername: otherUsername },
        { senderUsername: otherUsername, receiverUsername: username }
      ]
    }).sort({ createdAt: 1 }); 

    const unreadMessages = messages.filter(msg => msg.receiverUsername === username && !msg.read);
    if (unreadMessages.length > 0) {
      await Message.updateMany(
        { _id: { $in: unreadMessages.map(m => m._id) } },
        { $set: { read: true } }
      );
    }

    res.json(messages);

  } catch (error) {
    console.error(`GET /chat/:otherUsername ERROR:`, error);
    res.status(500).json({ error: "Internal server error" });
  }
});

router.post("/send", async (req, res) => {
  try {
    const { senderUsername, receiverUsername, text } = req.body;

    if (!senderUsername || !receiverUsername || !text) {
      return res.status(400).json({ error: "senderUsername, receiverUsername, and text are required" });
    }

    if (senderUsername === receiverUsername) {
      return res.status(400).json({ error: "Cannot send message to yourself" });
    }

    const receiver = await User.findOne({ username: receiverUsername });
    if (!receiver) {
      return res.status(404).json({ error: "The user you are trying to message does not exist" });
    }

    const msg = new Message({
      senderUsername,
      receiverUsername,
      text
    });

    await msg.save();
    res.status(201).json(msg);

  } catch (error) {
    console.error("POST /chat/send ERROR:", error);
    res.status(500).json({ error: "Internal server error" });
  }
});

module.exports = router;
