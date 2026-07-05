# Stripe Offer Finalization Integration (Legacy/Optional)

This document is kept as a reference only.
The app is currently configured to use a dummy payment flow, not Stripe.

This app now uses Stripe PaymentSheet for accepted chat offers.

## 1) Required app runtime flags

Run the app with:

```bash
flutter run --dart-define=STRIPE_PUBLISHABLE_KEY=pk_test_xxx --dart-define=STRIPE_PAYMENT_SHEET_ENDPOINT=https://your-domain.com/stripe/payment-sheet-session
```

- `STRIPE_PUBLISHABLE_KEY`: Stripe publishable key.
- `STRIPE_PAYMENT_SHEET_ENDPOINT`: backend endpoint that creates Stripe customer, ephemeral key, and payment intent.

## 2) Request contract from app to backend

POST to `STRIPE_PAYMENT_SHEET_ENDPOINT` with JSON:

```json
{
  "roomId": "room_123",
  "messageId": "msg_456",
  "listingId": "listing_789",
  "offerAmountInr": 250000,
  "buyerId": "uid_buyer",
  "sellerId": "uid_seller",
  "currency": "inr"
}
```

## 3) Response contract from backend to app

Return JSON:

```json
{
  "customerId": "cus_xxx",
  "ephemeralKey": "ephkey_xxx",
  "paymentIntentClientSecret": "pi_xxx_secret_xxx",
  "paymentIntentId": "pi_xxx"
}
```

## 4) Backend example (Node + Express)

Install:

```bash
npm i express stripe firebase-admin cors
```

Use this server template:

```js
const express = require('express');
const cors = require('cors');
const stripe = require('stripe')(process.env.STRIPE_SECRET_KEY);
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();

const app = express();

// JSON parser for normal API routes
app.use('/stripe/payment-sheet-session', express.json());
app.use(cors({ origin: true }));

app.post('/stripe/payment-sheet-session', async (req, res) => {
  try {
    const {
      roomId,
      messageId,
      listingId,
      offerAmountInr,
      buyerId,
      sellerId,
      currency = 'inr',
    } = req.body;

    if (!roomId || !messageId || !listingId || !offerAmountInr || !buyerId || !sellerId) {
      return res.status(400).json({ error: 'Missing required fields.' });
    }

    const amount = Math.round(Number(offerAmountInr) * 100);
    if (!Number.isFinite(amount) || amount <= 0) {
      return res.status(400).json({ error: 'Invalid offer amount.' });
    }

    const customer = await stripe.customers.create({
      metadata: { buyerId },
    });

    const ephemeralKey = await stripe.ephemeralKeys.create(
      { customer: customer.id },
      { apiVersion: '2025-03-31.basil' }
    );

    const paymentIntent = await stripe.paymentIntents.create({
      amount,
      currency,
      customer: customer.id,
      automatic_payment_methods: { enabled: true },
      metadata: {
        roomId,
        messageId,
        listingId,
        buyerId,
        sellerId,
      },
    });

    // Optional immediate write so you can audit intent mapping before webhook confirms
    await db
      .collection('chat_rooms')
      .doc(roomId)
      .collection('messages')
      .doc(messageId)
      .set(
        {
          offerPaymentStatus: 'processing',
          paymentGateway: 'stripe',
          offerPaymentIntentId: paymentIntent.id,
          offerPaymentUpdatedAt: new Date().toISOString(),
        },
        { merge: true }
      );

    return res.json({
      customerId: customer.id,
      ephemeralKey: ephemeralKey.secret,
      paymentIntentClientSecret: paymentIntent.client_secret,
      paymentIntentId: paymentIntent.id,
    });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'Failed to initialize Stripe payment.' });
  }
});

// IMPORTANT: raw body for webhook signature verification
app.post(
  '/stripe/webhook',
  express.raw({ type: 'application/json' }),
  async (req, res) => {
    const sig = req.headers['stripe-signature'];
    let event;

    try {
      event = stripe.webhooks.constructEvent(
        req.body,
        sig,
        process.env.STRIPE_WEBHOOK_SECRET
      );
    } catch (err) {
      console.error('Webhook signature verification failed:', err.message);
      return res.status(400).send(`Webhook Error: ${err.message}`);
    }

    if (event.type === 'payment_intent.succeeded') {
      const pi = event.data.object;
      const { roomId, messageId } = pi.metadata || {};

      if (roomId && messageId) {
        await db
          .collection('chat_rooms')
          .doc(roomId)
          .collection('messages')
          .doc(messageId)
          .set(
            {
              offerPaymentStatus: 'paid',
              offerPaymentIntentId: pi.id,
              offerPaymentUpdatedAt: new Date().toISOString(),
            },
            { merge: true }
          );
      }
    }

    if (event.type === 'payment_intent.payment_failed') {
      const pi = event.data.object;
      const { roomId, messageId } = pi.metadata || {};

      if (roomId && messageId) {
        await db
          .collection('chat_rooms')
          .doc(roomId)
          .collection('messages')
          .doc(messageId)
          .set(
            {
              offerPaymentStatus: 'failed',
              offerPaymentIntentId: pi.id,
              offerPaymentUpdatedAt: new Date().toISOString(),
            },
            { merge: true }
          );
      }
    }

    return res.status(200).json({ received: true });
  }
);

const port = process.env.PORT || 8080;
app.listen(port, () => {
  console.log(`Stripe backend listening on ${port}`);
});
```

## 5) Stripe CLI for local testing

```bash
stripe login
stripe listen --forward-to localhost:8080/stripe/webhook
```

Copy the webhook secret (`whsec_...`) into `STRIPE_WEBHOOK_SECRET`.

## 6) Firestore fields used by the app

Offer message document fields:
- `offerStatus`: `pending`, `accepted`, `rejected`
- `offerPaymentStatus`: `unpaid`, `processing`, `paid`, `failed`
- `paymentGateway`: `stripe`
- `offerPaymentIntentId`: Stripe payment intent ID
- `offerPaymentUpdatedAt`: ISO timestamp

## 7) Security checklist

- Keep secret key and webhook secret only on backend.
- Verify Stripe webhook signatures.
- Enforce auth on payment-sheet-session endpoint.
- Validate that caller is the buyer for the room/message.
- Validate amount and listing ownership server-side before creating payment intent.
