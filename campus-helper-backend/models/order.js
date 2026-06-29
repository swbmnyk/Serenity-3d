const mongoose = require('mongoose');

const orderSchema = new mongoose.Schema(
  {
    orderId:          { type: String, required: true, unique: true },
    canteen:          { type: String },          
    canteenId:        { type: String },          
    items:            { type: Object },
    totalAmount:      { type: Number },
    packagingFee:     { type: Number, default: 0 },
    platformFee:      { type: Number, default: 0 },
    deliveryFee:      { type: Number, default: 0 },
    amount:           { type: Number },          
    currency:         { type: String, default: "INR" },
    orderType:        { type: String, default: "Takeaway" },
    deliveryLocation: { type: String, default: null },
    deliveryDetails:  { type: String, default: null },
    pickupCode:       { type: String, default: null },
    deliveryCode:     { type: String, default: null },
    riderPhone:       { type: String, default: null },
    canteenPhone:     { type: String, default: null },

    status:           { type: String, default: "PENDING_PAYMENT" },
    razorpayOrderId:  { type: String, default: null },
    paymentId:        { type: String, default: null },
    signature:        { type: String, default: null },
    paidAt:           { type: Date,   default: null },
    expiresAt:        { type: Date,   default: null },

    userId:           { type: String, default: null },
    userName:         { type: String, default: null },
    userEmail:        { type: String, default: null },
    userHall:         { type: String, default: null },
    userPhone:        { type: String, default: null },

    orderStatus:      { type: String, default: "PLACED" },

    estimatedPrepTime: { type: Number, default: 0 },   
    prepStartedAt:     { type: Date,   default: null },

    instructions:      { type: String, default: null },

    cancellationReason: { type: String, default: null },
    isRefunded:         { type: Boolean, default: false },

    ratedItems:        { type: [String], default: [] },
  },

  { timestamps: true }
);

module.exports = mongoose.model('Order', orderSchema);
