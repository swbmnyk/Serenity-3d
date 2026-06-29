const mongoose = require("mongoose");

const rideRequestSchema = new mongoose.Schema(
  {

    userId:    { type: String, required: true },
    userName:  { type: String, required: true },
    userPhone: { type: String, default: "" },
    userEmail: { type: String, default: "" },
    userRoll:  { type: String, default: "" },
    fcmToken:  { type: String, default: "" },

    from:     { type: String, required: true },
    to:       { type: String, required: true },
    dateTime: { type: Date,   required: true },

    status: {
      type:    String,
      enum:    ["pending", "matched", "solo_decision", "driver_assigned", "cancelled"],
      default: "pending",
    },

    groupId:    { type: String, default: null }, 
    groupSize:  { type: Number, default: null }, 
    matchedWith: [{ type: String }],             

    amountPaid:       { type: Number, default: 0 },   
    commission:       { type: Number, default: 0 },   
    razorpayOrderId:  { type: String, default: null }, 
    razorpayPaymentId:{ type: String, default: null },
    razorpaySignature:{ type: String, default: null },
    paymentVerified:  { type: Boolean, default: false },

    soloDecisionDeadline: { type: Date, default: null }, 
    soloExtraOrderId:     { type: String, default: null }, 

    refundAmount:     { type: Number, default: 0 },
    refundId:         { type: String, default: null },  
    refundProcessed:  { type: Boolean, default: false },

    driverName:   { type: String, default: "" },
    driverNumber: { type: String, default: "" },
  },
  { timestamps: true }
);

module.exports = mongoose.model("RideRequest", rideRequestSchema);
